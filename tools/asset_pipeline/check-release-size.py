import argparse,json,sys
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument("release",type=Path)
a=p.parse_args()
root=a.release
if not root.is_dir() or not list(root.rglob("*.exe")):
    p.error("Expected a dedicated Windows release directory containing an EXE")
files=[f for f in root.rglob("*") if f.is_file()]
total=sum(f.stat().st_size for f in files)
budget=json.loads(Path(__file__).with_name("quality-budget.json").read_text())
print(f"Installed release: {total/1e9:.3f} GB ({len(files)} files)")
for f in sorted(files,key=lambda f:f.stat().st_size,reverse=True)[:15]:
    print(f"{f.stat().st_size/1e6:9.2f} MB {f.relative_to(root)}")
sys.exit(1 if total>budget["max_bytes"] else 0)
