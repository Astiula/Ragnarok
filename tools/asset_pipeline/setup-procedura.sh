#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DEST="$ROOT/tools/asset_pipeline/Procedura"
command -v codex >/dev/null || { echo "Install and authenticate Codex first"; exit 1; }
if [ ! -d "$DEST/.git" ]; then
  git clone https://github.com/SpatiaOS/Procedura.git "$DEST"
fi
cd "$DEST"
bash scripts/install-mcp.sh --agent codex
echo "Restart Codex, then open it in $DEST"
git rev-parse HEAD
