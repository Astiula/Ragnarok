#!/usr/bin/env bash
# Run in the real Radeon desktop session with the isolated project prepared by this job.
set -euo pipefail
candidate_dir=$(cd -- "$(dirname -- "$0")" && pwd)
job_dir=$(dirname -- "$candidate_dir")
project="$job_dir/project"
runtime=assets/packs/default/terrain/rocks/rocks.glb
godot_bin=/home/kondar/.local/bin/godot
profile=$(mktemp -d "$job_dir/host-rocks.XXXXXXXX")
mkdir -p "$profile"/{config,data,cache,external,logs,previews}
export XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data"
export XDG_CACHE_HOME="$profile/cache" TMPDIR="$profile/external"
cmp "$candidate_dir/rocks.glb" "$project/$runtime"
cmp "$candidate_dir/accepted.glb" "$project/comparison/accepted.glb"
cmp "$candidate_dir/rock_check.gd" "$project/comparison/rock_check.gd"
sha256sum "$candidate_dir/rocks.glb" "$candidate_dir/accepted.glb" "$candidate_dir/rock_check.gd" > "$profile/inputs.sha256"
printf '%s\n' "$profile"
for resolution in 1280x720 1920x1080; do
    for mode in uncapped capped; do
        export ROCK_BENCHMARK_RESOLUTION="$resolution" ROCK_BENCHMARK_MODE="$mode"
        export ROCK_PREVIEWS="$profile/previews/$resolution-$mode"
        mkdir -p "$ROCK_PREVIEWS"
        timeout 600 "$godot_bin" --path "$project" --display-driver x11 --rendering-method gl_compatibility \
            --audio-driver Dummy --script res://comparison/rock_check.gd -- --visual \
            > "$profile/logs/$resolution-$mode.log" 2>&1
        test -s "$profile/logs/$resolution-$mode.log"
        rg -q 'Using Device: AMD .*radeonsi' "$profile/logs/$resolution-$mode.log"
        rg -q 'ROCK_VISUAL_DONE errors=0' "$profile/logs/$resolution-$mode.log"
    done
done
