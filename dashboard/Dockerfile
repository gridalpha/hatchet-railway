# Hatchet dashboard (React app + hatchet-api) for Railway.
#
# Same shape as engine/Dockerfile: the published image plus the migrate and
# admin binaries, a psql client, and a boot step that resolves the shared
# encryption keysets and seeds the first admin user.
FROM ghcr.io/hatchet-dev/hatchet/hatchet-migrate:latest AS migrate
FROM ghcr.io/hatchet-dev/hatchet/hatchet-admin:latest AS admin

FROM ghcr.io/hatchet-dev/hatchet/hatchet-dashboard:latest

USER root

RUN apk add --no-cache postgresql-client openssl

COPY --from=migrate /hatchet/hatchet-migrate /hatchet/hatchet-migrate
COPY --from=admin /hatchet/hatchet-admin /hatchet/hatchet-admin

COPY common/railway-bootstrap.sh /hatchet/railway-bootstrap.sh
COPY common/railway-store-keys.sql /hatchet/railway-store-keys.sql
COPY dashboard/entrypoint.sh /hatchet/railway-entrypoint.sh

RUN chmod +x /hatchet/railway-bootstrap.sh /hatchet/railway-entrypoint.sh \
 && sh -n /hatchet/railway-bootstrap.sh \
 && sh -n /hatchet/railway-entrypoint.sh

# The image's nginx ENTRYPOINT execs CMD, so only CMD is replaced here; the
# dashboard's own /entrypoint.sh is still what finally runs.
CMD ["/hatchet/railway-entrypoint.sh"]
