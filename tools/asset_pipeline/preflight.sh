#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$HOME/.bun/bin:$PATH"
command -v codex
command -v git
command -v python3
test -f "${PROCEDURA_HOME:-$HOME/Procedura}/mcp/workflow.py"
df -h "$HOME"
git -C "${VIKING_REPO:-$HOME/Viking-Gods}" status --short --branch
cd "${PROCEDURA_HOME:-$HOME/Procedura}"
python3 mcp/workflow.py doctor
python3 mcp/workflow.py status
