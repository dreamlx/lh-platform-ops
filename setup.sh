#!/usr/bin/env bash
# LH Platform Ops skill — setup.
# Ensures `lh-ops` CLI (0.4.0+) is available, then captures platform token +
# API base URL into ~/.lh-ops/credentials[.<site>].json (mode 0600).
set -euo pipefail

SITE=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --site)
      SITE="${2:-}"
      [ -n "$SITE" ] || { echo "--site requires a non-empty name"; exit 1; }
      shift 2
      ;;
    *)
      echo "Usage: $0 [--site <name>]"
      exit 1
      ;;
  esac
done

if [ -n "$SITE" ]; then
  CRED_FILE="${HOME}/.lh-ops/credentials.${SITE}.json"
else
  CRED_FILE="${HOME}/.lh-ops/credentials.json"
fi

echo "==> LH Platform Ops — setup"

# --- 1. ensure lh-ops is available (npm global) --------------------------
if command -v lh-ops >/dev/null 2>&1; then
  echo "    lh-ops found on PATH: $(command -v lh-ops) ($(lh-ops --version 2>/dev/null || echo unknown))"
else
  echo "    lh-ops not found — installing from npm: npm i -g lh-ops"
  npm install -g lh-ops || {
    echo "    npm install failed (permissions? check your npm prefix)."
    echo "    Run 'npm i -g lh-ops' manually, then re-run ./setup.sh"
    exit 1
  }
  echo "    installed: $(command -v lh-ops)"
fi

# --- 2. capture token + base URL -----------------------------------------
if [ -f "$CRED_FILE" ] && grep -q accessToken "$CRED_FILE" 2>/dev/null; then
  echo "    Existing credentials at $CRED_FILE — keeping. (Delete it or use `lh-ops login` to refresh.)"
  echo "==> done"
  exit 0
fi

echo
echo "Enter your LH platform credentials (use 'lh-ops login' for full Operator JWT,"
echo "or paste a scoped service-account token lh_pat_... for PAT-supported routes)."
read -r -p "LH platform token (lh_pat_... or Operator JWT): " TOKEN
read -r -p "LH API base [https://launchhill.com/api]: " BASE
BASE="${BASE:-https://launchhill.com/api}"

[ -n "$TOKEN" ] || { echo "token required"; exit 1; }
mkdir -p "$(dirname "$CRED_FILE")"

# Write mode 0600 — key is `accessToken`, matching lh-ops StoredCredentials.
( umask 077; cat > "$CRED_FILE" <<EOF
{
  "apiBase": "$BASE",
  "accessToken": "$TOKEN"
}
EOF
)

echo "    wrote $CRED_FILE (mode 0600)"
if [ -n "$SITE" ]; then
  echo "==> done. Try: lh-ops --site $SITE org list"
else
  echo "==> done. Try: lh-ops org list"
fi
