#!/usr/bin/env bash
# LH Platform Ops skill — setup.
# Ensures the `lh-ops` CLI is available, then captures the platform token +
# base URL into ~/.lh-ops/credentials.json (read by lh-ops on every call).
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CRED_FILE="${HOME}/.lh-ops/credentials.json"

echo "==> LH Platform Ops — setup"

# --- 1. ensure lh-ops is available (npm global) --------------------------
# lh-ops is published to npm (lh-ops@0.1.0) — `npm i -g lh-ops` is the clean
# install (no monorepo clone, no tsc/build). Auto-install if missing.
if command -v lh-ops >/dev/null 2>&1; then
  echo "    lh-ops found on PATH: $(command -v lh-ops)"
else
  echo "    lh-ops not found — installing from npm: npm i -g lh-ops"
  npm install -g lh-ops || {
    echo "    npm install failed (permissions? try sudo, or fix your npm prefix)."
    echo "    Run 'npm i -g lh-ops' manually, then re-run ./setup.sh"
    exit 1
  }
  echo "    installed: $(command -v lh-ops)"
fi

# --- 2. capture token + base URL -----------------------------------------
if [ -f "$CRED_FILE" ] && grep -q token "$CRED_FILE" 2>/dev/null; then
  echo "    Existing credentials at $CRED_FILE — keeping. (Delete it to reconfigure.)"
  echo "==> done"
  exit 0
fi

echo
echo "Enter your LH platform credentials (ask your LH admin for a scoped token)."
read -r -p "LH platform token (lh_pat_...): " TOKEN
read -r -p "LH API base [https://launchhill.com/api]: " BASE
BASE="${BASE:-https://launchhill.com/api}"

[ -n "$TOKEN" ] || { echo "token required"; exit 1; }
mkdir -p "$(dirname "$CRED_FILE")"

# Write 600 — contains a credential. Key is `accessToken` (NOT `token`) —
# matches lh-ops StoredCredentials / what `lh-ops login` writes, so loadCredentials reads it.
( umask 077; cat > "$CRED_FILE" <<EOF
{
  "apiBase": "$BASE",
  "accessToken": "$TOKEN"
}
EOF
)

echo "    wrote $CRED_FILE (mode 600)"
echo "==> done. Try: lh-ops org list   (or node .../dist/index.js org list)"
