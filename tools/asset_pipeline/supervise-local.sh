#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$HOME/.bun/bin:$PATH"
export VIKING_REPO="${VIKING_REPO:-$HOME/Viking-Gods}"
export PROCEDURA_HOME="${PROCEDURA_HOME:-$HOME/Procedura}"
export VIKING_WORK="${VIKING_WORK:-$HOME/Viking-Production}"
export VIKING_ARCHIVE="${VIKING_ARCHIVE:-/media/kondar/1TB25/Viking-Gods-Production}"
cd "$VIKING_REPO"
mkdir -p "$VIKING_WORK/logs"
exec 8>"$VIKING_WORK/supervisor.lock"
flock -n 8 || { echo "Supervisor already running"; exit 1; }
[[ -d "$VIKING_ARCHIVE" && -w "$VIKING_ARCHIVE" ]] || { echo "Archive disk unavailable"; exit 1; }
mountpoint -q "$(dirname "$VIKING_ARCHIVE")" || { echo "Archive disk not mounted"; exit 1; }
mkdir -p "$VIKING_ARCHIVE/backups" "$VIKING_ARCHIVE/logs"
[[ -z "$(git status --porcelain)" ]] || { echo "Uncommitted changes: preserve and inspect before starting"; exit 1; }
git pull --ff-only
backup="$VIKING_ARCHIVE/backups/pre-rebuild-$(date +%Y%m%d-%H%M%S).tar.gz"
tar -czf "$backup.tmp" -C "$VIKING_REPO" assets asset_sources scripts
tar -tzf "$backup.tmp" >/dev/null
mv "$backup.tmp" "$backup"
sha256sum "$backup" > "$backup.sha256"
log="$VIKING_ARCHIVE/logs/supervisor-$(date +%Y%m%d-%H%M%S).log"
# Run the host manager outside the Codex sandbox so Git publication remains possible.
# A repair agent may inspect failures but must not publish or bypass approvals.
for attempt in 1 2 3; do
  set +e
  bash tools/asset_pipeline/rebuild-all.sh 2>&1 | tee -a "$log"
  code=${PIPESTATUS[0]}
  set -e
  if [[ "$code" == 0 ]]; then
    echo "Asset queue returned success. Final engine and Windows validation still required."
    exit 0
  fi
  [[ "$attempt" != 3 ]] || break
  echo "Attempt $attempt failed; requesting bounded diagnosis."
  codex exec --add-dir "$VIKING_WORK" --add-dir "$PROCEDURA_HOME" --add-dir "$VIKING_REPO" "Diagnose the failed Viking Gods rebuild from $VIKING_WORK/rebuild/production-status.json and job logs. Read production instructions. Respect active Procedura hooks. Do not change approval policy, discard runs, delete assets, alter receipts or publish Git changes. Repair only a demonstrable production script defect, with tests. If an active run or authorization blocks maintenance, report it and stop. Do not launch another rebuild manager. Report the exact blocker." 2>&1 | tee -a "$log" || break
  if [[ -n "$(git status --porcelain)" ]]; then
    echo "Repair or partial assets require review before publication; preserved."
    exit 1
  fi
done
echo "Production blocked. Log: $log"
exit 1
