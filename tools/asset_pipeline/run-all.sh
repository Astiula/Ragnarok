#!/usr/bin/env bash
set -euo pipefail
export VIKING_REPO="${VIKING_REPO:-$HOME/Viking-Gods}"
export VIKING_WORK="${VIKING_WORK:-$HOME/Viking-Production}"
export PROCEDURA_HOME="${PROCEDURA_HOME:-$HOME/Procedura}"
export PATH="$HOME/.local/bin:$HOME/.bun/bin:$PATH"
cd "$VIKING_REPO"
git pull --ff-only
P="$VIKING_REPO/tools/asset_pipeline"
bash "$P/create-folders.sh"
bash "$P/preflight.sh"
mkdir -p "$VIKING_WORK"
python3 -m venv "$VIKING_WORK/texture-venv"
PY="$VIKING_WORK/texture-venv/bin/python"
"$PY" -c 'import numpy,PIL' || "$PY" -m pip install numpy pillow
"$PY" "$P/generate-textures.py" "$VIKING_WORK/textures" --size "${TEXTURE_SIZE:-2048}"
echo "Textures generated. Codex will publish verified assets job by job."
cd "$PROCEDURA_HOME"
codex "Read $P/PRODUCTION.md and $P/jobs.txt. Textures already generated at $VIKING_WORK/textures; inspect and publish them before new jobs. If an active run blocks work, resume it with its existing reference or ask for maintenance approval. Use $P/validate-assets.py on each GLB, record results, integrate and push each verified job. Continue sequentially until blocked. Never claim untested Godot integration."
