#!/bin/bash
# Loads API keys for the dev scripts. Order: existing env vars, then a .env file at the repo root.
# Inside a Claude cloud session the proxy adds the real keys, so the placeholder "proxy-injected" is used.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
if [ -f "$ROOT/.env" ]; then set -a; . "$ROOT/.env"; set +a; fi
ROBLOX_API_KEY="${ROBLOX_API_KEY:-proxy-injected}"
GEMINI_API_KEY="${GEMINI_API_KEY:-proxy-injected}"
# header files via process substitution keep keys out of the process list
roblox_header() { printf 'x-api-key: %s\n' "$ROBLOX_API_KEY"; }
