import json, struct, sys
from pathlib import Path
def validate(p):
    with p.open("rb") as f:
        magic,version,length=struct.unpack("<4sII",f.read(12))
        assert magic==b"glTF" and version==2 and length==p.stat().st_size,"Invalid GLB header"
        n,kind=struct.unpack("<I4s",f.read(8))
        assert kind==b"JSON","Missing JSON chunk"
        d=json.loads(f.read(n))
        assert d.get("meshes") and any(m.get("primitives") for m in d["meshes"]),"No meshes"
        for item in d.get("images",[])+d.get("buffers",[]):
            assert not item.get("uri") or item["uri"].startswith("data:"),"External dependency"
        return {"file":str(p),"meshes":len(d["meshes"]),"images":len(d.get("images",[])),"skins":len(d.get("skins",[])),"animations":len(d.get("animations",[]))}
if __name__=="__main__":
    for arg in sys.argv[1:]: print(json.dumps(validate(Path(arg))))
