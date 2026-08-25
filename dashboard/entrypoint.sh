#!/bin/sh
# hatchet-dashboard on Railway: nginx serving the React app on :80 and proxying
# /api to the hatchet-api process on :8080 inside the same container.
set -eu

. /hatchet/railway-bootstrap.sh

echo "[railway-entrypoint] starting hatchet-dashboard url=${SERVER_URL:-unset}"

railway_bootstrap

# Creates the first admin user and the default tenant. Both steps check for an
# existing row first, so a later deploy never reverts a changed password.
if [ -n "${ADMIN_EMAIL:-}" ] && [ -n "${ADMIN_PASSWORD:-}" ]; then
  n=0
  until /hatchet/hatchet-admin seed; do
    n=$((n + 1))
    if [ "$n" -ge 5 ]; then
      echo "[railway-entrypoint] seeding failed after $n attempts"
      exit 1
    fi
    echo "[railway-entrypoint] seed attempt $n failed, retrying in 10s"
    sleep 10
  done
fi

exec /entrypoint.sh "$@"
