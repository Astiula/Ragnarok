import argparse, json
from pathlib import Path
import numpy as np
from PIL import Image

MATERIALS = {
"steel":((135,145,151),.35,1),"bronze":((150,99,48),.43,1),"gold":((185,140,55),.3,1),"iron":((82,85,87),.55,1),
"ash_wood":((151,113,72),.65,0),"leather":((83,48,30),.75,0),"wool":((112,105,91),.9,0),"stone":((105,108,110),.85,0),
"ice":((155,197,215),.22,0),"snow":((230,237,240),.85,0),"soil":((82,62,43),.9,0),"grass":((66,94,38),.85,0),
"bark":((90,66,45),.88,0),"water":((44,91,112),.12,0),"skin":((176,126,98),.65,0),"hair":((76,48,31),.65,0),"fur":((95,83,70),.9,0)}
def noise(rng,n,k):
    a=rng.random((k,k))
    x=np.arange(n)*k/n
    i=x.astype(int); t=x-i; t=t*t*(3-2*t)
    b=a[:,i]*(1-t)+a[:,(i+1)%k]*t
    return b[i,:]*(1-t[:,None])+b[(i+1)%k,:]*t[:,None]
def save(path,a):
    Image.fromarray(np.uint8(np.clip(a,0,1)*255+.5)).save(path)
def generate(root,n):
    for idx,(name,(rgb,rough,metal)) in enumerate(MATERIALS.items()):
        p=root/name; p.mkdir(parents=True,exist_ok=True)
        rng=np.random.default_rng(1982+idx)
        h=sum(noise(rng,n,k)*w for k,w in [(4,.35),(16,.25),(64,.2),(256,.12)])+.08*rng.random((n,n))
        if name in ("ash_wood","bark","hair","fur"):
            x=np.arange(n)[None,:]/n
            h=.65*h+.35*(.5+.5*np.sin(2*np.pi*(24*x+2*noise(rng,n,8))))
        c=np.array(rgb)/255
        save(p/"basecolor.png",c[None,None,:]*(.72+.56*h[:,:,None]))
        save(p/"height.png",h)
        save(p/"roughness.png",rough+(h-.5)*.18)
        save(p/"metallic.png",np.full((n,n),metal))
        dx=(np.roll(h,-1,1)-np.roll(h,1,1))*2
        dy=(np.roll(h,-1,0)-np.roll(h,1,0))*2
        normal=np.stack([-dx,dy,np.ones_like(h)],axis=-1)
        normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
        save(p/"normal.png",normal*.5+.5)
        for f in p.glob("*.png"):
            with Image.open(f) as im:
                assert im.size==(n,n),f
                im.verify()
        (p/"provenance.json").write_text(json.dumps({"generator":"Viking Gods procedural textures","seed":1982+idx,"resolution":n,"source":"original synthetic noise; not scanned material"},indent=2))
        print(name,flush=True)
if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("output",type=Path);p.add_argument("--size",type=int,choices=[1024,2048,4096],default=2048)
    a=p.parse_args();generate(a.output,a.size)
