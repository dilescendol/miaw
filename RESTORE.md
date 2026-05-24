# Recovery: redeploy tn-bypass on a fresh VPS

If the live VPS gets banned, swapped, or simply rebuilt, this is the
shortest path back to a healthy bypass stack pointing at the same
domain.

## Prerequisites on the new VPS

- Ubuntu 22.04 / 24.04 LTS (or anything with Docker Engine + compose v2)
- Open ports 22, 80, 443, 47129, 47130 in the cloud firewall
- Public IPv4 address — note it down

## Steps

1. **Install Docker** (skip if already there):
   ```bash
   curl -fsSL https://get.docker.com | sh
   sudo usermod -aG docker $USER
   ```
   Log out + back in so the group change takes effect.

2. **Make the github repo public** (just for the clone window) and
   pull this repo:
   ```bash
   sudo mkdir -p /opt && sudo chown $USER:$USER /opt
   cd /opt
   git clone https://github.com/dilescendol/miaw.git tn-bypass
   cd tn-bypass
   ```
   Flip the repo back to private once the clone is done.

3. **Bring the stack up**. The bootstrap script generates a fresh
   bearer token, renders the Caddyfile, runs `docker compose up -d`,
   and applies the iptables rate-limit rules:
   ```bash
   bash scripts/bootstrap.sh
   sudo bash deploy/firewall.sh
   ```

4. **Update DNS**: Cloudflare → `flare.dilcendol.web.id` → A record →
   target = new VPS IP, **DNS only** (no orange cloud). Caddy will
   automatically request a Let's Encrypt cert within ~30s of the DNS
   propagating.

5. **Update the TetoNova panel**:
   - `Settings → Proxy bypass`
   - Proxy host: new VPS IP
   - SOCKS5 port: `47129`
   - HTTP CONNECT port: `47130`
   - FlareSolverr endpoint: `https://flare.dilcendol.web.id/v1`
   - FlareSolverr token: `cat /opt/tn-bypass/.bearer-token`

6. **Smoke test** (run from your laptop):
   ```bash
   curl -i https://flare.dilcendol.web.id/v1            # expect 200
   curl --socks5 <new-ip>:47129 https://api.ipify.org   # expect <new-ip>
   curl --proxy http://<new-ip>:47130 https://api.ipify.org
   ```

The whole flow should take ~10 minutes from a fresh VPS to all-green
in the panel.

## Why the bearer token is regenerated, not pulled

The token in `.bearer-token` is intentionally **not** committed to the
git repo. The repo is briefly toggled to public during clone, and a
committed token would leak permanently to anyone who happened to
clone during that window. Regenerating once per restore plus updating
the panel is a few seconds of work in exchange for a real security
boundary.
