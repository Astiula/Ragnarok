#!/usr/bin/env bash
set -euo pipefail
REPO="${VIKING_REPO:-$HOME/Viking-Gods}"
PROC="${PROCEDURA_HOME:-$HOME/Procedura}"
WORK="${VIKING_WORK:-$HOME/Viking-Production}"
export VIKING_REPO="$REPO" PROCEDURA_HOME="$PROC" VIKING_WORK="$WORK"
export PATH="$HOME/.local/bin:$HOME/.bun/bin:$PATH"
test -d "$REPO/.git"
test -f "$PROC/mcp/workflow.py"
command -v codex >/dev/null
git -C "$REPO" pull --ff-only
mkdir -p "$WORK"/{references,textures,logs,completed,staging}
while IFS= read -r item; do
  [[ -n "$item" ]] || continue
  mkdir -p "$WORK/staging/$item" "$WORK/references/$item" "$REPO/assets/packs/default/$item" "$REPO/asset_sources/$item"
done < "$REPO/tools/asset_pipeline/jobs.txt"
for material in steel bronze ash_wood leather wool stone ice snow soil grass bark water; do
  mkdir -p "$WORK/textures/$material" "$REPO/assets/packs/default/textures/$material"
done
cd "$PROC"
python3 mcp/workflow.py status
echo "Codex: read $REPO/tools/asset_pipeline/PRODUCTION.md"
codex "Read $REPO/tools/asset_pipeline/PRODUCTION.md and follow it. Workspace: $WORK. Repository: $REPO. Procedura: $PROC."
