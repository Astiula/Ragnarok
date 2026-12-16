"""Generate deterministic, continuous mainland production mesh and placement plan.
Offline preparation only. No engine import, no final visual or collision acceptance.
Each adjacent hex shares boundary vertices; no geometry spans an abyss cell.
"""
import argparse,json,math,random,runpy
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument("--out",type=Path,required=True)
a=p.parse_args()
data=json.loads((Path(__file__).parent/"board_core.json").read_text())
out=a.out.resolve()
if out.exists():raise SystemExit("Choose a new output directory; no overwrite.")
out.mkdir(parents=True)
radius=data["world_radius_cm"]
cells={(q,r) for r,(lo,hi) in enumerate(data["mainland_bounds"]) for q in range(lo,hi+1)}
def center(q,r):return (math.sqrt(3)*radius*(q+.5*(r&1)),1.5*radius*r)
def terrain(q,r):return data["terrain_rows"][r][q]
def neighbors(p):
    q,r=p;o=r&1
    return [(q+o,r-1),(q+1,r),(q+o,r+1),(q+o-1,r+1),(q-1,r),(q+o-1,r-1)]
# Group adjacent mountains into continuous ridge regions; never one cone per cell.
mountains={c for c in cells if terrain(*c)=="M"}
groups=[]
while mountains:
    seed=min(mountains);mountains.remove(seed);region=[seed]
    for c in region:
        for n in neighbors(c):
            if n in mountains:mountains.remove(n);region.append(n)
    groups.append(region)
def noise(x,y):
    return .52*math.sin(x/610+y/470)+.31*math.sin(x/220-y/330)+.17*math.sin((x+y)/96)
ridge_points=[center(*c) for group in groups for c in group]
def height(x,y):
    dist=min((math.hypot(x-u,y-v) for u,v in ridge_points),default=10000)
    envelope=math.exp(-(dist/420)**2)
    return 32*noise(x,y)+envelope*(130+75*noise(x+270,y-170)+40*math.sin((x+y)/180))
verts=[];indices={};faces=[]
def vertex(x,y):
    key=(round(x,4),round(y,4))
    if key not in indices:
        indices[key]=len(verts)+1;verts.append((key[0],key[1],height(*key)))
    return indices[key]
for q,r in sorted(cells):
    x,y=center(q,r);c=vertex(x,y)
    ring=[vertex(x+radius*math.cos(math.radians(90+60*k)),y+radius*math.sin(math.radians(90+60*k))) for k in range(6)]
    for k in range(6):faces.append((c,ring[k],ring[(k+1)%6]))
# OBJ positions in metres, Z-up. Unreal import axis/units must be verified, not assumed.
with (out/"mainland.obj").open("w") as f:
    f.write("# Ragnarok working ridge mesh; metres, Z-up; not final art\n")
    for x,y,z in verts:f.write(f"v {x/100:.6f} {y/100:.6f} {z/100:.6f}\n")
    for i,j,k in faces:f.write(f"f {i} {j} {k}\n")
rng=random.Random(301219)
spruce=runpy.run_path(str(Path(__file__).parent/'nordgran/forest.py'))['OBJECT']
placements=[]
for q,r in sorted(cells):
    t=terrain(q,r)
    if t not in ("F","M"):continue
    x,y=center(q,r);x+=rng.uniform(-45,45);y+=rng.uniform(-45,45)
    placements.append({"asset":spruce if t=="F" else "rocks","cell":[q,r],"position_cm":[x,y,height(x,y)],"yaw_deg":rng.randrange(360),"scale":round(rng.uniform(.15,.243) if t=="F" else rng.uniform(.8,1.15),3)})
(out/"placement-plan.json").write_text(json.dumps({"status":"working_plan_unvalidated","coordinate_system":"UE cm Z-up","mainland_cells":len(cells),"ridge_regions":len(groups),"variants":data["variants"],"placements":placements,"limitations":["low-resolution blockout mesh, needs sculpted detail and UV/materials","collision and navigation are separate","forest/rock placement requires reviewed asset bindings","bridge surfaces remain runtime-generated"]},indent=2))
print(f"Prepared {len(cells)} mainland hexes, {len(groups)} connected mountain regions, {len(placements)} placement candidates.")
