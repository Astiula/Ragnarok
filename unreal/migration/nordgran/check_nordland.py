"""Standard library checks for the native board candidate, independent of UE."""
from pathlib import Path
from types import SimpleNamespace
from collections import Counter
import json, hashlib, runpy, re, sys, math
from itertools import product
here=Path(__file__).resolve().parent
load=lambda f: json.loads((here/f).read_text())
api=runpy.run_path(str(here/'build_nordland.py'),run_name='nordland_test')
forest=runpy.run_path(str(here/'forest.py'),run_name='nordgran_test')
forest['preflight'](here)
for line in (here/'SHA256.txt').read_text().splitlines():
    sha,p=line.split('  ',1)
    assert hashlib.sha256((here/p).read_bytes()).hexdigest()==sha
data=load('../board_core.json')
source=(here.parents[1]/'RagnarokUnreal/Source/RagnarokUnreal/RagnarokBoardData.h').read_text()
assert re.findall(r'TEXT\("([PMIFR]{30})"\)',source)==data['terrain_rows']
assert [[int(a),int(b)] for a,b in re.findall(r'FIntPoint\((\d+),(\d+)\)',source.split('Mainland[30]=')[1].split(';')[0])]==data['mainland_bounds']
heights=load('heights.json')
main={(x,y) for y,(l,h) in enumerate(data['mainland_bounds']) for x in range(l,h+1)}
assert len(main)==heights["cells"]==722
assert len(heights['tops'])==len(heights['centers'])==900
for y,x in product(range(30),repeat=2):
    i=y*30+x
    a,b=heights['centers'][i],heights['tops'][i]
    assert -50<=a<=b<300
    if (x,y) not in main: assert a==b==0
for v in data['variants']:
    assert not main.intersection(map(tuple,v['island']+[v['connector']]))
assert Counter(s['label'] for s in data['starts'])['Wojownicy']==2
assert len(data['starts'])==14
for swap,sx,sy in product((False,True),(-1,1),(-1,1)):
    w,h,d=heights['dims']
    u,v=(h,w) if swap else (w,h)
    yaw,ax,ay=api['orientation'](SimpleNamespace(x=u,y=v,z=d),SimpleNamespace(x=sx*3400,y=sy*3600))
    x,y=ax*sx*u,ay*sy*v
    if yaw: x,y=-y,x
    assert (x,y)==(w,h)
assert api['pick'](['p.RockNear','p.RockFar'],['rockfar'])=='p.RockFar'
for call in (lambda:api['pick'](['one','two'],[]),lambda:forest['verify_target']('bad.uproject',here,False),lambda:forest['verify_target']('RagnarokUnreal.uproject',here,True)):
    try:call()
    except RuntimeError:pass
    else:raise AssertionError('missing refusal')
print('OK 722 mainland cells, 900 heights, 5 layouts, 8 FBX axis permutations, hash and conflict checks')
if '--without-glbs' not in sys.argv:
    print('GLB sources',sorted(api['verify']()))
