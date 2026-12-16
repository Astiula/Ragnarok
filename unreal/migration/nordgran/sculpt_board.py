"""Rebuild mainland in a new directory. blender -b --factory-startup -P sculpt_board.py -- <output>"""
from pathlib import Path
from math import sin, cos, radians, sqrt, exp, hypot
import sys,json,random
import bpy
import numpy as np
from mathutils import Vector
out=Path(sys.argv[-1]).resolve()
out.mkdir(parents=True,exist_ok=False)
data=json.loads(Path(__file__).resolve().parents[1].joinpath("board_core.json").read_text())
R=data["world_radius_cm"]
assert R==150
def center(q,r):return (sqrt(3)*R*(q+.5*(r%2)),1.5*R*r)
land={(q,r):data["terrain_rows"][r][q] for r,(lo,hi) in enumerate(data["mainland_bounds"]) for q in range(lo,hi+1)}
def tone(x,y):
    return .44*sin(.008*x-.006*y)+.24*sin(x*.016+y*.021)+.21*cos(x*.046-y*.018)+.11*sin(x*.095+y*.056)
palette={'F':(.063,.155,.069),'P':(.29,.295,.12),'I':(.4,.69,.79),'R':(.018,.19,.32),'M':(.24,.215,.18)}
def surface(p):
    x,y=center(*p)
    a=tone(x,y)
    t=land[p]
    if t=='M':
        h=115+62*(sin(x*.004+y*.002+sin(.005*y))+.4*cos(y*.008))+43*a
    else:h={'I':36+22*a,'F':9+11*a,'P':4+7*a,'R':-10}[t]
    return round(h,3)
z={k:surface(k) for k in land}
idx={};v=[];faces=[];classes=[];edges={};tiles={}
D=7
for q,r in sorted(land):
    X,Y=center(q,r)
    corners=[(R*cos(radians(90+60*k)),R*sin(radians(90+60*k))) for k in range(6)]
    cell=set()
    for k in range(6):
        a,b=corners[k],corners[(k+1)%6]
        patch={}
        for i in range(D+1):
            for j in range(D+1-i):
                x,y=round(X+(a[0]*i+b[0]*j)/D,4),round(Y+(a[1]*i+b[1]*j)/D,4)
                key=x,y
                if key not in idx:
                    idx[key]=len(v)
                    v.append((x,y))
                n=idx[key];cell.add(n);patch[i,j]=n
        for i in range(D):
            for j in range(D-i):
                faces.append((patch[i,j],patch[i+1,j],patch[i,j+1]))
                if i+j<D-1:faces.append((patch[i+1,j],patch[i+1,j+1],patch[i,j+1]))
            a0,b0=patch[D-i,i],patch[D-i-1,i+1]
            if (b0,a0) in edges:del edges[b0,a0]
            else:edges[a0,b0]=True
    tiles[q,r]=sorted(cell)
    classes.extend([land[q,r]]*(6*D*D))
# Interpolate neighbouring centres with compact support. Keep the 83 cm token seat flat.
xy=np.array(v)
points=np.array([center(*p) for p in land])
heights=np.array(list(z.values()))
mtn=np.array([t=='M' for t in land.values()])
H=[];strength=[]
for start in range(0,len(v),750):
    block=xy[start:start+750]
    dist=np.hypot(block[:,0,None]-points[:,0],block[:,1,None]-points[:,1])
    closest=dist.argmin(axis=1)
    w=np.maximum(0,1-dist/240)**3
    w/=w.sum(axis=1,keepdims=True)
    t=np.clip((dist.min(axis=1)-83)/43,0,1)
    t=t*t*(3-2*t)
    H.extend((w*heights).sum(axis=1)*t+heights[closest]*(1-t))
    strength.extend(t*(w*mtn).sum(axis=1))
xyz=[]
for (x,y),h,m in zip(v,H,strength):
    crease=abs(sin(.021*x+.008*y+1.6*tone(x*.72,y*.72)))
    detail=(21*tone(x*1.6,y*2.7)+36*(.66-crease))
    xyz.append((x,y,round(h+m*detail,3)))
# Exposed shoreline and cliff edges, never span voids or the five variable bridges.
skirt={}
for i,j in edges:
    for n in (i,j):
        if n not in skirt:
            x,y,h=xyz[n];skirt[n]=len(xyz)
            xyz.append((x,y,-96+14*tone(x,y)))
    faces.extend([(j,i,skirt[i]),(j,skirt[i],skirt[j])])
    classes.extend(['S','S'])
palette['S']=(.115,.086,.073)
colors=[]
for f,t in zip(faces,classes):
    for n in f:
        x,y,h=xyz[n];p=np.array(palette[t])
        if t=='M':
            snow=min(1,max(0,(h-145+28*tone(x*1.2,y*1.8))/37))
            p=p*(1-snow)+np.array([.79,.86,.92])*snow
        a=.89+.29*tone(x,y)+.21*tone(x*2.7,y*2.4)+.11*sin(.31*h+.009*x)
        colors.append((*np.clip(p*a,.002,.96),1))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.unit_settings.system='METRIC'
sc.unit_settings.scale_length=.01
name="SM_Nordland"
mesh=bpy.data.meshes.new(name)
mesh.from_pydata(xyz,[],faces);mesh.update()
assert not mesh.validate() and len(mesh.polygons)==len(classes)
c=mesh.color_attributes.new(name="Ground",type='BYTE_COLOR',domain='CORNER')
c.data.foreach_set('color',np.asarray(colors,'f').ravel())
uv=mesh.uv_layers.new(name='Surface')
coords=np.asarray(xyz)[np.asarray(faces).ravel()]
uvw=np.column_stack(((coords[:,0]+.43*coords[:,2])/600,(coords[:,1]+.23*coords[:,2])/600))
uv.data.foreach_set('uv',uvw.astype('f').ravel())
mat=bpy.data.materials.new("M_Nordland")
mat.use_nodes=True
vc=mat.node_tree.nodes.new('ShaderNodeVertexColor');vc.layer_name='Ground'
bs=mat.node_tree.nodes.get('Principled BSDF')
mat.node_tree.links.new(vc.outputs[0],bs.inputs[0]);bs.inputs['Roughness'].default_value=.88
mesh.materials.append(mat)
o=bpy.data.objects.new(name,mesh);sc.collection.objects.link(o)
o.select_set(True);bpy.context.view_layer.objects.active=o
for a in bpy.context.screen.areas:
    if a.type=='VIEW_3D':
        sp=a.spaces.active;sp.region_3d.view_distance=10300
        sp.region_3d.view_location=(3800,3200,0)
        sp.shading.color_type='VERTEX';sp.overlay.show_overlays=False
bpy.ops.wm.save_as_mainfile(filepath=str(out/(name+'.blend')),compress=True)
bpy.ops.export_scene.fbx(filepath=str(out/(name+'.fbx')),use_selection=True,apply_scale_options='FBX_SCALE_UNITS',axis_forward='-Y',axis_up='Z',mesh_smooth_type='FACE',bake_anim=False,path_mode='RELATIVE',colors_type='SRGB')
ordered=[(q,r) for r in range(30) for q in range(30)]
meta={'centers':[z.get(p,0) for p in ordered],'tops':[max((xyz[i][2] for i in tiles.get(p,[])),default=0) for p in ordered],
      'triangles':len(faces),'cells':len(land),'vertices':len(xyz),'dims':list(o.dimensions)}
(out/'heights.json').write_text(json.dumps(meta,indent=1)+'\n')
print('LAND',len(land),len(faces),o.dimensions[:])
