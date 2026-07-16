#!/usr/bin/env bash
# LH Platform Ops skill — setup.
# Ensures the `lh-ops` CLI is available, then captures the platform token +
# base URL into ~/.lh-ops/credentials.json (read by lh-ops on every call).
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CRED_FILE="${HOME}/.lh-ops/credentials.json"

echo "==> LH Platform Ops — setup"

# --- 1. ensure lh-ops is available ---------------------------------------
if command -v lh-ops >/dev/null 2>&1; then
  echo "    lh-ops found on PATH: $(command -v lh-ops)"
elif [ -x "$HOME/Projects/LH-projects/lh-enterprise/packages/lh-ops/dist/index.js" ]; then
  echo "    lh-ops dist found at ~/Projects/LH-projects/lh-enterprise/packages/lh-ops/dist"
  echo "    (invoke via: node ~/Projects/LH-projects/lh-enterprise/packages/lh-ops/dist/index.js <cmd>)"
  echo "    Tip: npm link it or alias lh-ops=... for convenience."
else
  cat <<'EOF'
    lh-ops NOT found. Install one of:
      a) npm install -g @dreamlx/lh-ops        # once published
      b) git clone https://github.com/dreamlx/lh-enterprise \
         && cd lh-enterprise/packages/lh-ops && npm install && npm run build \
         && npm link
    Re-run ./setup.sh after installing.
EOF
  exit 1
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
