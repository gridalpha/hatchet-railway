#!/bin/sh
# Shared boot sequence for every Hatchet control-plane role on Railway.
#
# Railway gives services no start ordering and no shared filesystem, while the
# API, gRPC engine, controllers and scheduler must all load the *same* Tink
# keysets. No Railway variable can generate a keyset, so the first container to
# boot generates one with hatchet-admin and stores it in the Hatchet database;
# every later container reads that row. Migrations run here too - goose takes a
# Postgres session lock, so concurrent roles serialise safely.

set -eu

: "${DATABASE_URL:?DATABASE_URL is required}"

log() { echo "[railway-bootstrap] $*"; }

wait_for_postgres() {
  n=0
  until psql "$DATABASE_URL" -c 'SELECT 1' >/dev/null 2>&1; do
    n=$((n + 1))
    if [ "$n" -ge 60 ]; then
      log "postgres did not become reachable"
      exit 1
    fi
    [ "$n" -eq 1 ] && log "waiting for postgres"
    sleep 5
  done
  log "postgres is reachable"
}

apply_migrations() {
  n=0
  until /hatchet/hatchet-migrate; do
    n=$((n + 1))
    if [ "$n" -ge 10 ]; then
      log "migrations failed after $n attempts"
      exit 1
    fi
    log "migration attempt $n failed, retrying in 10s"
    sleep 10
  done
  log "schema is up to date"
}

read_key() {
  psql "$DATABASE_URL" -tAqX -c "SELECT $1 FROM railway_hatchet_bootstrap WHERE id = 'default'"
}

resolve_keysets() {
  if [ -n "${SERVER_ENCRYPTION_MASTER_KEYSET:-}" ]; then
    log "using operator-supplied encryption keysets"
    return 0
  fi

  psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -qX \
    -c "CREATE TABLE IF NOT EXISTS railway_hatchet_bootstrap (
          id text PRIMARY KEY,
          master_keyset text NOT NULL,
          jwt_private_keyset text NOT NULL,
          jwt_public_keyset text NOT NULL,
          cookie_secrets text NOT NULL,
          created_at timestamptz NOT NULL DEFAULT now())" >/dev/null

  if [ -z "$(read_key master_keyset)" ]; then
    d=$(mktemp -d)
    /hatchet/hatchet-admin keyset create-local-keys --key-dir "$d" >/dev/null
    printf '%s %s\n' "$(openssl rand -hex 16)" "$(openssl rand -hex 16)" >"$d/cookie_secrets"

    # psql runs the backticks in its own working directory, so store-keys.sql
    # reads the files by relative name. ON CONFLICT DO NOTHING settles the race
    # when several roles boot at once - whoever inserts first wins for all.
    (cd "$d" && psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -qX -f /hatchet/railway-store-keys.sql) >/dev/null
    rm -rf "$d"
    log "generated encryption keysets"
  fi

  SERVER_ENCRYPTION_MASTER_KEYSET=$(read_key master_keyset)
  SERVER_ENCRYPTION_JWT_PRIVATE_KEYSET=$(read_key jwt_private_keyset)
  SERVER_ENCRYPTION_JWT_PUBLIC_KEYSET=$(read_key jwt_public_keyset)

  if [ -z "$SERVER_ENCRYPTION_MASTER_KEYSET" ]; then
    log "could not read encryption keysets from the database"
    exit 1
  fi

  export SERVER_ENCRYPTION_MASTER_KEYSET SERVER_ENCRYPTION_JWT_PRIVATE_KEYSET SERVER_ENCRYPTION_JWT_PUBLIC_KEYSET

  if [ -z "${SERVER_AUTH_COOKIE_SECRETS:-}" ]; then
    SERVER_AUTH_COOKIE_SECRETS=$(read_key cookie_secrets)
    export SERVER_AUTH_COOKIE_SECRETS
  fi

  log "encryption keysets loaded"
}

railway_bootstrap() {
  wait_for_postgres
  apply_migrations
  resolve_keysets
}
