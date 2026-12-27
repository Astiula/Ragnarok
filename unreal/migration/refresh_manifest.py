"""Refresh existing reviewed allowlist against a published Git commit; no new assets guessed."""
import argparse, json, subprocess
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument("--ref",default="origin/main")
p.add_argument("--write",action="store_true")
a=p.parse_args()
root=Path(__file__).resolve().parents[2]
def git(*args):
    return subprocess.check_output(["git","-C",str(root),*args],text=True).strip()
ref=git("rev-parse",a.ref+"^{commit}")
manifest=root/"unreal/migration/assets.json"
data=json.loads(manifest.read_text())
for item in data["assets"]:
    line=git("ls-tree",ref,"--",item["source"])
    if not line: raise SystemExit("Missing reviewed source "+item["source"])
    meta,path=line.split("\t",1)
    mode,kind,sha=meta.split()
    if kind!="blob" or path!=item["source"]: raise SystemExit("Unexpected tree entry")
    size=int(git("cat-file","-s",sha))
    if sha!=item["git_blob"]:
        print("CHANGED:",path,sha)
        item["destination"]=item["destination"].split("_rev_")[0]+"_rev_"+sha[:12]
    item.update(git_blob=sha,bytes=size)
data["source_commit"]=ref
if a.write:
    manifest.write_text(json.dumps(data,indent=2)+"\n")
    print("Manifest updated; review diff before import.")
else:
    print("Dry run:",ref,len(data["assets"]),"reviewed assets")
