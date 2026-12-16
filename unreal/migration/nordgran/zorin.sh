#!/usr/bin/env bash
# Execute from a NEW checkout of the Nordland branch. No edits to installed UE.
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
root=$(cd "$here/../../.." && pwd -P)
project="$root/unreal/RagnarokUnreal"
uproject="$project/RagnarokUnreal.uproject"
disk=/media/kondar/1TB25
engine="$disk/UnrealEngine/5.5.2/Engine"
editor="$engine/Binaries/Linux/UnrealEditor"
build="$engine/Build/BatchFiles/Linux/Build.sh"
stop() { printf 'STOP %s\n' "$*" >&2; exit 1; }
[[ -f "$uproject" ]] || stop "Brak projektu"
mountpoint -q "$disk" || stop "Brak dysku $disk"
[[ "$root" == "$disk/Ragnarok-Nordland" ]] || stop "Użyj oddzielnego katalogu $disk/Ragnarok-Nordland"
[[ -x "$editor" && -r "$build" ]] || stop "Brak UE 5.5.2 lub Build.sh"
command -v bwrap >/dev/null || stop "Potrzebny bwrap do montowania silnika tylko do odczytu"
[[ -d "$HOME/Viking-Production" ]] || stop "Brak katalogu blokady produkcji"
exec 9>>"$HOME/Viking-Production/production.lock"
flock -n 9 || stop "Trwa produkcja"
if pgrep -u "$UID" -f '(^|/)([U]nrealEditor(-Cmd)?|[b]lender|[g]odot[^ /]*|[p]roduction-manager.py|[r]ebuild-all.sh|[r]esume-ragnarok.sh)( |$)' >/dev/null; then
    stop "Wykryto równoległą pracę. Nie zamknięto żadnego procesu."
fi
cd "$root"
python3 "$here/check_forest.py"
python3 "$here/check_nordland.py"
python3 "$here/../check_board_core.py"
guard=(bwrap --die-with-parent --bind / / --dev-bind /dev /dev --ro-bind "$disk/UnrealEngine" "$disk/UnrealEngine")
"${guard[@]}" /bin/true || stop "Nie można zabezpieczyć katalogu UE"
mkdir -p "$project/Saved/Migration"
log="$project/Saved/Migration/run-$(date +%Y%m%d-%H%M%S)-$$"
map="$project/Content/Ragnarok/Maps/Nordland.umap"
report="$project/Saved/Migration/nordland.json"
# UE 5.5.2 setup always tries to chmod its bundled .NET host. Inside the
# build namespace only, point that one file at a private, disposable copy.
build_editor() (
    set -euo pipefail
    local host="$engine/Binaries/ThirdParty/DotNet/8.0.300/linux-x64/dotnet"
    local work
    [[ -f "$host" && -r "$host" && ! -L "$host" ]] || stop "Brak pliku .NET UE 5.5.2 w $host"
    work=$(mktemp -d "$project/Saved/Migration/dotnet.XXXXXXXX")
    trap 'rm -f -- "$work/dotnet"; rmdir -- "$work"' EXIT
    install -m 700 -- "$host" "$work/dotnet"
    local -a isolated=("${guard[@]}" --bind "$work/dotnet" "$host")
    "${isolated[@]}" bash -ec '
        [[ "$1" -ef "$2" && -w "$1" && -x "$1" && ! -w "$3" ]]
    ' _ "$host" "$work/dotnet" "$engine" || stop "Nie można odizolować programu dotnet"
    echo "UE 5.5.2 chroniony. Kompilator używa tymczasowej kopii dotnet."
    if [[ "${1:-}" == --check ]]; then
        exit 0
    fi
    "${isolated[@]}" bash "$build" RagnarokUnrealEditor Linux Development -Project="$uproject" -NoEngineChanges -MaxParallelActions=1 -NoHotReloadFromIDE
)
if [[ "${1:-}" == --check ]]; then
    build_editor --check
    exit 0
fi
if [[ ! -s "$map" ]]; then
    build_editor 2>&1 | tee "$log-build.log"
    "${guard[@]}" "$editor" "$uproject" /Engine/Maps/Entry -ExecutePythonScript="$here/build_nordland.py" -unattended -nop4 -NoSound -nosplash -NoLiveCoding -abslog="$log-import.log"
fi
[[ -s "$map" && -s "$report" ]] || stop "Import nieukończony. Zobacz $log-import.log"
python3 - "$report" <<'PY'
import sys,json
d=json.load(open(sys.argv[1]))
if d.get('status')!='saved_pending_pie' or d.get('map')!='/Game/Ragnarok/Maps/Nordland':
    raise SystemExit('STOP sprawdź raport przed uruchomieniem')
PY
"${guard[@]}" "$editor" "$uproject" /Game/Ragnarok/Maps/Nordland -nop4 -NoSound -NoLiveCoding -abslog="$log-editor.log"
