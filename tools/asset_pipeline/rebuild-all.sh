#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$HOME/.bun/bin:$PATH"
export VIKING_REPO="${VIKING_REPO:-$HOME/Viking-Gods}"
export PROCEDURA_HOME="${PROCEDURA_HOME:-$HOME/Procedura}"
BASE="${VIKING_WORK:-$HOME/Viking-Production}"
export VIKING_WORK="$BASE/rebuild"
cd "$VIKING_REPO"
P="$VIKING_REPO/tools/asset_pipeline"
mkdir -p "$VIKING_WORK"/{logs,completed,staging,references,textures}
exec 9>"$BASE/production.lock"
flock -n 9 || { echo "Another production manager is active"; exit 1; }
export VIKING_JOBS="$VIKING_WORK/jobs.txt"
if [[ ! -f "$VIKING_JOBS" ]]; then
  [[ -z "$(git status --porcelain)" ]] || { echo "Repository has uncommitted changes"; exit 1; }
  { echo weapons/mjolnir; cat "$P/jobs.txt"; } | awk 'NF && !seen[$0]++' > "$VIKING_JOBS.tmp"
  mv "$VIKING_JOBS.tmp" "$VIKING_JOBS"
  git rev-parse HEAD > "$VIKING_WORK/original-commit"
fi
PY="$BASE/texture-venv/bin/python"
if [[ ! -x "$PY" ]]; then
  python3 -m venv "$BASE/texture-venv"
fi
"$PY" -c 'import numpy, PIL' || "$PY" -m pip install numpy pillow
if [[ ! -f "$VIKING_WORK/textures.ready" ]] || [[ "$(cat "$VIKING_WORK/textures.ready")" != "1024" ]]; then
  "$PY" "$P/generate-textures.py" "$VIKING_WORK/textures" --size "1024"
  printf "%s\n" 1024 > "$VIKING_WORK/textures.ready"
fi
echo "Checking existing Procedura run; no active run will be discarded automatically."
(cd "$PROCEDURA_HOME" && python3 mcp/workflow.py doctor && python3 mcp/workflow.py status)
echo "Unattended mode requires prior approval of both Procedura MCP tools in Codex."
echo "If approval or validation blocks a job, the manager stops and retains its state."
"$PY" "$P/production-manager.py"
