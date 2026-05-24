#!/usr/bin/env bash
# Re-render deploy/Caddyfile from the template (substituting the
# bearer token from .bearer-token) and hot-reload Caddy without
# restarting the container.
set -euo pipefail
cd /opt/tn-bypass
TOKEN=$(cat .bearer-token)
sed "s|__FLARE_BEARER_TOKEN__|$TOKEN|g" deploy/Caddyfile.template > deploy/Caddyfile
echo "Rendered deploy/Caddyfile"
docker compose exec -T caddy caddy reload --config /etc/caddy/Caddyfile
echo "Reloaded Caddy"
