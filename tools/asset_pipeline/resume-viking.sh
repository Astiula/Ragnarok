#!/usr/bin/env bash
# Run only one production supervisor. Never discard partial work.
set -Eeuo pipefail
export VIKING_REPO="${VIKING_REPO:-$HOME/Viking-Gods}"
export PROCEDURA_HOME="${PROCEDURA_HOME:-$HOME/Procedura}"
export VIKING_WORK="${VIKING_WORK:-$HOME/Viking-Production/rebuild}"
export PATH="$HOME/.local/bin:$HOME/.bun/bin:$PATH"
ARCHIVE="${VIKING_ARCHIVE:-/media/kondar/1TB25/Viking-Gods-Production}"
mountpoint -q "$(dirname "$ARCHIVE")" || { echo "External disk unavailable"; exit 1; }
mkdir -p "$ARCHIVE/logs" "$VIKING_WORK/tmp"
export TMPDIR="$VIKING_WORK/tmp"
exec 9>"$VIKING_WORK/auto-resume.lock"
flock -n 9 || { echo "Another resume supervisor is active"; exit 1; }
cd "$VIKING_REPO"
while true; do
    mountpoint -q "$(dirname "$ARCHIVE")" || exit 1
    if [[ -n "$(git status --porcelain)" ]]; then
        echo "STOP: partial repository changes preserved; validate and prepare handoff before resuming."
        git status --short
        exit 1
    fi
    log="$ARCHIVE/logs/attempt-$(date +%Y%m%d-%H%M%S).log"
    set +e
    bash tools/asset_pipeline/rebuild-all.sh 2>&1 | tee "$log"
    rc=${PIPESTATUS[0]}
    set -e
    (( rc != 0 )) || { echo "Queue returned success; Windows validation still required."; exit 0; }
    (( rc != 2 )) || { echo "Deferred jobs remain."; exit 2; }
    if ! grep -Eiq 'usage limit|usage_limit_reached|hit your.*limit' "$log"; then
        echo "STOP: non-quota failure; see $log"
        exit "$rc"
    fi
    delay=$(python3 - "$log" <<'PY'
import re, sys
from datetime import datetime, timedelta
from pathlib import Path
lines = Path(sys.argv[1]).read_text(errors="replace").splitlines()
matches = [re.search(r"try again at\s+(\d{1,2}):(\d{2})\s*(AM|PM)\s*\.?\s*$", line, re.I)
           for line in lines if "usage limit" in line.lower()]
matches = [m for m in matches if m]
if not matches:
    print(18000)
else:
    m = matches[-1]
    now = datetime.now().astimezone()
    hour, minute = int(m[1]), int(m[2])
    if not 1 <= hour <= 12 or not 0 <= minute <= 59:
        print(18000)
    else:
        target = now.replace(hour=hour % 12 + (12 if m[3].upper()=="PM" else 0),
                             minute=minute, second=0, microsecond=0)
        if target <= now:
            target += timedelta(days=1)
        print(max(60, int((target-now).total_seconds())+60))
PY
)
    echo "Quota reset wait: $delay seconds; resume at $(date -d "+$delay seconds")"
    sleep "$delay"
done
