# tn-bypass

Replacement for the deprecated `tn-api` service. The TetoNova app does
all of its scraping client-side; this stack only hosts the bypass
plumbing the panel UI is already wired up for:

| Service       | Port  | Public surface                       | Used by                        |
| ------------- | ----- | ------------------------------------ | ------------------------------ |
| Dante (SOCKS5) | 47129 | TCP on the VPS public IP             | Android OkHttp                 |
| tinyproxy     | 47130 | TCP on the VPS public IP             | Android WebView (HTTP CONNECT) |
| FlareSolverr  | 8191  | `https://flare.dilcendol.web.id/v1` (Caddy) | In-app challenge solver |

## Bring-up

```bash
cd /opt/tn-bypass
bash scripts/bootstrap.sh
```

The script generates `.bearer-token` once, renders `deploy/Caddyfile`
from `Caddyfile.template`, runs `docker compose up -d`, and applies the
iptables rate limits in `deploy/firewall.sh`.

Print the token any time:

```bash
cat /opt/tn-bypass/.bearer-token
```

## Panel configuration

In the TetoNova control panel under `Settings → Proxy bypass &
FlareSolverr`:

- **Enabled**: on
- **Proxy host**: `167.172.68.73` (or the VPS IP)
- **SOCKS5 port**: `47129`
- **HTTP CONNECT port**: `47130`
- **FlareSolverr endpoint**: `https://flare.dilcendol.web.id/v1`
- **FlareSolverr token**: contents of `.bearer-token`

## Operational notes

- Cloudflare DNS for `flare.dilcendol.web.id` must be in **DNS-only**
  mode (orange cloud off) so the Caddy ACME HTTP-01 challenge resolves
  to the VPS, not the Cloudflare edge.
- The two TCP proxies bind directly on `0.0.0.0` and rely on iptables
  `connlimit` + `hashlimit` for abuse mitigation. Open relays attract
  traffic fast; the rate limits cap a single source IP at 24
  concurrent connections and 60 new conns/min, which is plenty for a
  legitimate user but punishes scanners.
- Caddy reverse-proxy gates FlareSolverr behind `Authorization: Bearer
  <token>`. Without the header, every path returns `401`.
- The `tn-api_caddy_data` and `tn-api_caddy_config` Docker volumes
  carry the existing Let's Encrypt cert from the old stack so the
  domain doesn't have to re-issue.

## Restore the old stack

```bash
ls /opt/_archive/
sudo cp -r /opt/_archive/tn-api /opt/
cd /opt/tn-api
mv docker-compose.yml.legacy.* docker-compose.yml
docker compose up -d
```

The Sept-2026 backup tarball lives at `~tn/_backup_<timestamp>.tar.gz`.
