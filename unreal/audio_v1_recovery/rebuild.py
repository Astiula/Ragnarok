#!/usr/bin/env python3
"""Regenerate the original synthesis sources, validate locally, publish atomically.
No Unreal/Godot invocation; no modification to an existing destination.
Requires Python 3.10+, espeak, numpy, scipy.
"""
import collections,csv,hashlib,json,os,shutil,subprocess,sys,tempfile,wave
from pathlib import Path
from array import array

def require(condition,msg):
    if not condition: raise RuntimeError(msg)

src=Path(__file__).resolve().parent
require(len(sys.argv)==2,"Usage: python3 rebuild.py NEW_DESTINATION")
target=Path(sys.argv[1]).absolute()
require(not target.exists() and not target.is_symlink(),"Destination exists; preserve it and select a new path")
require(target.parent.is_dir(),"Destination parent missing")
require(shutil.which("espeak"),"Install espeak using approved package management")
import numpy,scipy
env=os.environ.copy()
for key in ("OMP_NUM_THREADS","OPENBLAS_NUM_THREADS","MKL_NUM_THREADS","NUMEXPR_NUM_THREADS"):env[key]="1"
temp=Path(tempfile.mkdtemp(prefix=".ragnarok-audio-recovery-",dir=target.parent))
root=temp/"pack"
print("Recovery workspace:",temp,flush=True)
subprocess.run([sys.executable,str(src/"generate.py"),str(root)],check=True,env=env)
manifest=json.loads((root/"audio_manifest.json").read_text())
expected=set()
for char in manifest["characters"]:
    ident=char["id"]
    for lang in manifest["locales"]:
        for ev in manifest["voice_events"]:
            for i in range(1,manifest["voice_variants"]+1):expected.add(f"voices/{lang}/{ident}/{ev}_{i:02}.wav")
    for ev in manifest["norwegian_phrases"]:expected.add(f"voices/nb/{ident}/{ev}_01.wav")
    for ev in manifest["vocalizations"]:
        for i in range(1,manifest["vocalization_variants"]+1):expected.add(f"vocalizations/{ident}/{ev}_{i:02}.wav")
for cat,names in manifest["sfx"].items():
    for name in names:
        for i in range(1,manifest["sfx_variants"]+1):expected.add(f"sfx/{cat}/{name}_{i:02}.wav")
music={f'music/{t["id"]}.wav':t["duration_seconds"] for t in manifest["music"]}
expected.update(music)
actual={p.relative_to(root).as_posix() for p in root.rglob("*.wav")}
require(actual==expected and len(actual)==3420,"Missing or extra WAV files")
with (root/"voice_lines.csv").open(encoding="utf-8-sig",newline="") as f:voice=list(csv.DictReader(f))
require(len(voice)==2670 and {v["path"] for v in voice}=={p for p in expected if p.startswith("voices/")},"Voice CSV coverage mismatch")
index=[];counts=collections.Counter();seconds=collections.Counter()
for rel in sorted(actual):
    p=root/rel
    with wave.open(str(p),"rb") as w:
        rate=w.getframerate();n=w.getnframes();channels=w.getnchannels()
        require(w.getsampwidth()==2 and w.getcomptype()=="NONE" and n>0,"Invalid PCM: "+rel)
        require((rate,channels)==((24000,1) if rel.startswith("voices/") else (32000,2) if rel in music else (32000,1)),"Unexpected audio format: "+rel)
        pcm=array("h");pcm.frombytes(w.readframes(n))
        if sys.byteorder!="little":pcm.byteswap()
        require(len(pcm)==n*channels and 0<max(abs(min(pcm)),abs(max(pcm)))<32767,"Silent/clipped/truncated PCM: "+rel)
    duration=n/rate
    if rel in music:require(duration==music[rel],"Music duration mismatch: "+rel)
    cat=rel.split("/")[0];counts[cat]+=1;seconds[cat]+=duration
    index.append({"path":rel,"sha256":hashlib.sha256(p.read_bytes()).hexdigest(),"bytes":p.stat().st_size,"seconds":duration,"sample_rate":rate,"channels":channels})
require(dict(counts)=={"music":8,"sfx":292,"vocalizations":450,"voices":2670},"Unexpected group counts")
(root/"file_index.json").write_text(json.dumps({"schema":1,"files":index},indent=2),encoding="utf-8")
reference="c66809a8c010a8d2177f2bc50c85e76feef0d7cbe0f36fa0e5a05b6f4def6f8e"
actual_intro=next(v["sha256"] for v in index if v["path"]=="music/intro.wav")
report={"status":"local_offline_checks_passed","counts":dict(counts),"duration_seconds":dict(seconds),"intro_seconds":120,"original_intro_sha256":reference,"regenerated_intro_sha256":actual_intro,"intro_byte_identical":actual_intro==reference,"numpy":numpy.__version__,"scipy":scipy.__version__,"espeak":subprocess.check_output(["espeak","--version"],text=True).strip(),"limitations":"Locally regenerated synthetic audio; hashes can differ across library and voice engine versions. Not a byte-for-byte transfer. No listening or UE runtime acceptance."}
(root/"validation.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
for name in ("generate.py","import_unreal.py","select_audio.py","README_PL.md","rebuild.py"):shutil.copy2(src/name,root/name)
require(not target.exists() and not target.is_symlink(),"Destination appeared during generation")
root.rename(target);temp.rmdir()
print(json.dumps(report,indent=2));print("AUDIO READY:",target,flush=True)
