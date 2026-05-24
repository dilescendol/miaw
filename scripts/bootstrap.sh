#!/usr/bin/env bash
# Bring the bypass stack up from a clean checkout. Idempotent — safe to
# re-run after editing Caddyfile.template or sockd.conf.
set -euo pipefail
cd "$(dirname "$0")/.."

# 1. Bearer token — 32 random URL-safe chars, stored in .bearer-token
#    so the panel admin can copy/paste once.
if [ ! -f .bearer-token ]; then
	openssl rand -base64 32 | tr -d '=+/' | head -c 32 > .bearer-token
	echo "Generated new FlareSolverr bearer token."
fi

TOKEN=$(cat .bearer-token)

# 2. Render Caddyfile from template. The template lives in
#    deploy/Caddyfile.template; the runtime version is what Caddy
#    actually loads (bind-mounted via docker-compose.yml).
sed "s|__FLARE_BEARER_TOKEN__|$TOKEN|g" deploy/Caddyfile.template > deploy/Caddyfile
echo "Rendered deploy/Caddyfile with bearer token."

# 3. Bring up the stack.
echo "== docker compose up -d =="
docker compose up -d

# 4. Wait briefly so the firewall rules don't race with the proxy
#    binding to its port.
sleep 3

echo "== firewall harden =="
if [ "$(id -u)" -eq 0 ]; then
	bash deploy/firewall.sh
else
	echo "(skipping iptables/ufw — not running as root)"
	echo "Run as root to apply firewall rules:"
	echo "  sudo bash /opt/tn-bypass/deploy/firewall.sh"
fi

echo "== status =="
docker compose ps

echo
echo "Bearer token (paste into TetoNova panel):"
echo "  $TOKEN"
echo
echo "Endpoints:"
echo "  SOCKS5 (Dante):       <vps-ip>:47129"
echo "  HTTP CONNECT (tiny):  <vps-ip>:47130"
echo "  FlareSolverr:         https://flare.dilcendol.web.id/v1"
