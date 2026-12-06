#!/usr/bin/env bash
# Run from the reference GPU desktop after importing the tested isolated project.
set -euo pipefail
project=$(realpath "${1:?isolated project path}")
profile=$(realpath "${2:?existing directory in the production workspace tmp}")
godot_bin=${3:?Godot executable}
archive=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$profile"/{config,data,cache,external,logs,previews}
export XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data"
export XDG_CACHE_HOME="$profile/cache" TMPDIR="$profile/external"
cmp "$archive/accepted.glb" "$project/comparison/accepted.glb"
cmp "$archive/tree_check.gd" "$project/comparison/tree_check.gd"
(cd "$project" && sha256sum -c "$archive/runtime.sha256" --quiet)
export TREE_BENCHMARK=1
for TREE_RESOLUTION in 1280x720 1920x1080; do
    export TREE_RESOLUTION
    for TREE_FPS_CAP in 0 60; do
        export TREE_FPS_CAP
        for repetition in 1 2 3; do
            label="$TREE_RESOLUTION-cap$TREE_FPS_CAP-run$repetition"
            export TREE_PREVIEWS="$profile/previews/$label"
            mkdir -p "$TREE_PREVIEWS"
            timeout 600 "$godot_bin" --path "$project" --display-driver x11 \
                --rendering-method gl_compatibility --audio-driver Dummy \
                --script res://comparison/tree_check.gd -- --visual > "$profile/logs/$label.log" 2>&1
            rg -q 'Using Device: AMD .*radeonsi' "$profile/logs/$label.log"
            rg -q 'VISUAL errors=0' "$profile/logs/$label.log"
        done
    done
done
