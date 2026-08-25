# hatchet-railway

Deployment images for running the [Hatchet](https://github.com/hatchet-dev/hatchet)
control plane on [Railway](https://railway.com) as separate roles.

Hatchet's own docker-compose deployment runs one-shot `hatchet-migrate` and
`hatchet-admin` containers and shares a generated config directory between the
engine, the API and the dashboard. Railway has no one-shot containers, no start
ordering, and volumes are strictly one-per-service — so each role bootstraps
itself instead:

1. wait for Postgres,
2. apply the schema (`hatchet-migrate`; goose takes a Postgres session lock, so
   roles booting together serialise),
3. resolve the Tink keysets — the first container generates them with
   `hatchet-admin keyset create-local-keys` and stores them in the Hatchet
   database, every later container reads that row, so the API, gRPC engine,
   controllers and scheduler all load identical keys.

| Directory | Base image | Role |
|---|---|---|
| `engine/` | `ghcr.io/hatchet-dev/hatchet/hatchet-engine` | gRPC API, controllers or scheduler, selected by `SERVER_SERVICES` |
| `dashboard/` | `ghcr.io/hatchet-dev/hatchet/hatchet-dashboard` | React dashboard on `:80` + `hatchet-api` on `:8080`, and first-admin seeding |

Set `RAILWAY_DOCKERFILE_PATH` to `engine/Dockerfile` or `dashboard/Dockerfile` on
each service; the build context is the repository root.

## Overrides

Everything is optional — the images generate what they need.

| Variable | Effect |
|---|---|
| `SERVER_ENCRYPTION_MASTER_KEYSET`, `SERVER_ENCRYPTION_JWT_PRIVATE_KEYSET`, `SERVER_ENCRYPTION_JWT_PUBLIC_KEYSET` | supply your own keysets; the database bootstrap is skipped entirely |
| `SERVER_AUTH_COOKIE_SECRETS` | supply your own session-cookie secrets |
| `SERVER_GRPC_BROADCAST_ADDRESS` | address workers dial; defaults to this service's Railway TCP proxy |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` | first admin user, created only when no user with that email exists |

All other [Hatchet configuration options](https://docs.hatchet.run/self-hosting/configuration-options)
are passed straight through.
