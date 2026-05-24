#!/usr/bin/env bash
# Per-IP rate limit on the open proxy ports. Without this an open
# SOCKS5/HTTP CONNECT relay gets discovered within hours and a single
# attacker can saturate the link with thousands of parallel connections.
# The kernel's connlimit module caps concurrent connections from any
# single source; recent + hashlimit caps new-connection rate.
set -euo pipefail

# 1. Hard cap: at most 24 concurrent connections per source IP to either
#    proxy. Past that, RST the new connection.
for PORT in 47129 47130; do
	iptables -C INPUT -p tcp --dport $PORT -m connlimit --connlimit-above 24 -j REJECT --reject-with tcp-reset 2>/dev/null \
		|| iptables -I INPUT 1 -p tcp --dport $PORT -m connlimit --connlimit-above 24 -j REJECT --reject-with tcp-reset
done

# 2. Soft cap: at most 60 new connections / minute per source. After
#    that, drop silently for 60s. Uses hashlimit so each source has its
#    own bucket.
for PORT in 47129 47130; do
	iptables -C INPUT -p tcp --dport $PORT -m hashlimit \
		--hashlimit-name "tnbp$PORT" --hashlimit-mode srcip \
		--hashlimit-above 60/minute --hashlimit-burst 80 -j DROP 2>/dev/null \
		|| iptables -I INPUT 2 -p tcp --dport $PORT -m hashlimit \
			--hashlimit-name "tnbp$PORT" --hashlimit-mode srcip \
			--hashlimit-above 60/minute --hashlimit-burst 80 -j DROP
done

# 3. Make sure ufw still allows the bypass ports through (these are the
#    same ones the panel UI is configured for).
ufw allow 47129/tcp comment 'TN bypass: SOCKS5 (Dante)' || true
ufw allow 47130/tcp comment 'TN bypass: HTTP CONNECT (tinyproxy)' || true
ufw allow 80/tcp comment 'Caddy HTTP (ACME challenge)' || true
ufw allow 443/tcp comment 'Caddy HTTPS (FlareSolverr endpoint)' || true

echo "== current iptables INPUT (head) =="
iptables -L INPUT -n --line-numbers | head -30
echo "== ufw status =="
ufw status numbered | head -20
echo "DONE"
