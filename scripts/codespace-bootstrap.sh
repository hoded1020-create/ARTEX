#!/usr/bin/env bash
# Bring ARTEX up from the published GHCR images on any Linux Docker host.
# No build, no compiler: pulls prebuilt images and starts the stack.
# Usage: bash scripts/codespace-bootstrap.sh
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f .env ] || cp .env.example .env

rand() { openssl rand -hex 32; }

if ! grep -qE '^POSTGRES_PASSWORD=.+' .env || grep -q '^POSTGRES_PASSWORD=change-me-please$' .env; then
  sed -i "s|^POSTGRES_PASSWORD=.*|POSTGRES_PASSWORD=$(rand)|" .env
fi
if ! grep -qE '^ARTEX_RUNNER_TOKEN=.+' .env; then
  sed -i "s|^ARTEX_RUNNER_TOKEN=.*|ARTEX_RUNNER_TOKEN=$(rand)|" .env
fi

# LLM: prefer an injected secret env, otherwise leave .env as-is.
if [ -n "${OPENAI_API_KEY:-}" ]; then
  sed -i "s|^OPENAI_API_KEY=.*|OPENAI_API_KEY=${OPENAI_API_KEY}|" .env
fi
sed -i "s|^ARTEX_LLM_PROVIDER=.*|ARTEX_LLM_PROVIDER=openai|" .env
sed -i "s|^ARTEX_LLM_BASE_URL=.*|ARTEX_LLM_BASE_URL=https://openrouter.ai/api/v1|" .env
sed -i "s|^ARTEX_LLM_MODEL=.*|ARTEX_LLM_MODEL=baidu/ernie-5.5-flash-preview:free|" .env

# Reachable from a port forwarder (Codespaces/Gitpod) rather than loopback only.
grep -q '^ARTEX_BIND_ADDR=' .env && sed -i 's|^ARTEX_BIND_ADDR=.*|ARTEX_BIND_ADDR=0.0.0.0|' .env

echo "[*] pulling prebuilt images (this is the slow part, ~1-2 GB)"
docker compose -f docker-compose.ghcr.yml pull
echo "[*] starting stack"
docker compose -f docker-compose.ghcr.yml up -d
docker compose -f docker-compose.ghcr.yml ps
echo "[+] UI -> port 8787"