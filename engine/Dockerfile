# Hatchet engine roles (gRPC API / controllers / scheduler) for Railway.
#
# The published image is used as-is; this layer only adds what a Railway
# deployment needs that a docker-compose one gets for free: the migrate and
# admin binaries (compose runs them as separate one-shot containers) and a psql
# client, so every role can bootstrap itself from the database instead of a
# shared config volume, which Railway's 1:1 volumes cannot express.
FROM ghcr.io/hatchet-dev/hatchet/hatchet-migrate:latest AS migrate
FROM ghcr.io/hatchet-dev/hatchet/hatchet-admin:latest AS admin

FROM ghcr.io/hatchet-dev/hatchet/hatchet-engine:latest

USER root

RUN apk add --no-cache postgresql-client

COPY --from=migrate /hatchet/hatchet-migrate /hatchet/hatchet-migrate
COPY --from=admin /hatchet/hatchet-admin /hatchet/hatchet-admin

COPY common/railway-bootstrap.sh /hatchet/railway-bootstrap.sh
COPY common/railway-store-keys.sql /hatchet/railway-store-keys.sql
COPY engine/entrypoint.sh /hatchet/railway-entrypoint.sh

RUN chmod +x /hatchet/railway-bootstrap.sh /hatchet/railway-entrypoint.sh \
 && sh -n /hatchet/railway-bootstrap.sh \
 && sh -n /hatchet/railway-entrypoint.sh

# The image ships no ENTRYPOINT, so replacing CMD keeps its own launcher shape.
CMD ["/hatchet/railway-entrypoint.sh"]
