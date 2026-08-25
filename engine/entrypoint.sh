#!/bin/sh
# hatchet-engine on Railway: gRPC API, controllers or scheduler, selected by
# SERVER_SERVICES.
set -eu

. /hatchet/railway-bootstrap.sh

# Workers dial the engine through Railway's TCP proxy, which is the only public
# surface that passes h2c through to the container. The proxy's port is assigned
# by Railway and can change, so resolve it at boot from the injected environment
# rather than freezing it into a variable.
if [ -z "${SERVER_GRPC_BROADCAST_ADDRESS:-}" ] && [ -n "${RAILWAY_TCP_PROXY_DOMAIN:-}" ]; then
  SERVER_GRPC_BROADCAST_ADDRESS="${RAILWAY_TCP_PROXY_DOMAIN}:${RAILWAY_TCP_PROXY_PORT}"
  export SERVER_GRPC_BROADCAST_ADDRESS
fi

echo "[railway-entrypoint] starting hatchet-engine services=${SERVER_SERVICES:-all} grpc_broadcast=${SERVER_GRPC_BROADCAST_ADDRESS:-unset}"

railway_bootstrap

exec /hatchet/hatchet-engine
