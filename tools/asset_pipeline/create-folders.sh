#!/usr/bin/env bash
set -euo pipefail
R="${VIKING_REPO:-$HOME/Viking-Gods}"
W="${VIKING_WORK:-$HOME/Viking-Production}"
cd "$R"
git pull --ff-only
mkdir -p "$W"/{references,textures,logs,completed,staging,renders,models,materials,exports,validation,audio,animations,backups}
A="$R/assets/packs/default"
mkdir -p "$A"/weapons/{mjolnir,gungnir,sword,axe,bow,arrows,shield}
mkdir -p "$A"/board/{map,die,counters,tiles,markers}
mkdir -p "$A"/equipment/{helmet,armor,clothing,accessories,boots,belts,capes}
mkdir -p "$A"/characters/{thor,odin,loki,heimdall,frey,magni,modi,tyr,vidar,dwalin,freke,gere,forseti,sif,uller,walkirie,einheriar,hela}
mkdir -p "$A"/creatures/{fenris,garm,jormungandr,surtur,thrym,fire_giant,frost_giant}
mkdir -p "$A"/landmarks/{yggdrasill,bifrost,asgard}
mkdir -p "$A"/terrain/{trees,rocks,mountains,glacier,river,forest,grass,hills,water,bridge}
mkdir -p "$A"/textures/{steel,bronze,gold,iron,ash_wood,leather,wool,stone,ice,snow,soil,grass,bark,water,skin,hair,fur}
mkdir -p "$A"/animations/{humanoid_rig,creature_rig,combat,idle,walk,run,attack,defense,hit,death,ragdoll}
mkdir -p "$A"/audio/{music,narration,ambient,weapons,combat,dice,footsteps,voices,weather}
mkdir -p "$A"/effects/{lightning,fire,smoke,fog,snow,rain,sparks,dust,water,magic,impact}
mkdir -p "$A"/physics/{collisions,ragdolls,destruction}
mkdir -p "$A"/intro/{scenes,characters,environment,narration}
mkdir -p "$A"/integration/{board,intro,battle_fpp_tpp}
mkdir -p tests/{models,textures,animations,physics,gameplay} asset_sources
while IFS= read -r item; do
  [[ -n "$item" ]] || continue
  [[ "$item" =~ ^[a-z_]+/[a-z_]+$ ]] || { echo "Invalid job: $item"; exit 1; }
  mkdir -p "$W"/{references,staging,renders,exports}/"$item" "$R/asset_sources/$item" "$A/$item"
done < tools/asset_pipeline/jobs.txt
find assets/packs/default asset_sources tests -type d -empty -exec touch '{}/.gitkeep' \;
if [[ "${1:-}" == "--publish" ]]; then
  if ! git diff --cached --quiet; then echo "Existing staged changes; commit them separately first."; exit 1; fi
  while IFS= read -r -d '' f; do git add -- "$f"; done < <(git ls-files --others --exclude-standard -z -- assets/packs/default asset_sources tests | while IFS= read -r -d '' f; do [[ "$f" == */.gitkeep ]] && printf '%s\0' "$f"; done)
  if ! git diff --cached --quiet; then git commit -m "Create complete asset directory structure"; fi
  git push origin HEAD
fi
echo "Directories ready: $R and $W"
