"""Offline geometry validation of the migration data, not an Unreal runtime test."""
from pathlib import Path
import json
from collections import deque
import random
data=json.loads((Path(__file__).parent/"board_core.json").read_text())
main={(q,r) for r,(a,b) in enumerate(data["mainland_bounds"]) for q in range(a,b+1)}
def neighbors(p):
    q,r=p;o=r&1
    return [(q+o,r-1),(q+1,r),(q+o,r+1),(q+o-1,r+1),(q-1,r),(q+o-1,r-1)]
def distance(a,b):
    dq=a[0]-a[1]//2-b[0]+b[1]//2;dr=a[1]-b[1]
    return max(abs(dq),abs(dr),abs(dq+dr))
def reachable(start,allowed):
    seen={start};queue=deque([start])
    while queue:
        for n in neighbors(queue.popleft()):
            if n in allowed and n not in seen:seen.add(n);queue.append(n)
    return seen
for i,v in enumerate(data["variants"]):
    island=set(map(tuple,v["island"]));c=tuple(v["connector"])
    assert len(island)==49 and not island&main and c not in main|island
    assert all(0<=q<30 and 0<=r<30 for q,r in main|island|{c})
    assert not any(n in main for p in island for n in neighbors(p))
    assert reachable(c,main|island|{c})==main|island|{c}
    assert reachable(next(iter(island)),main|island)==island
    for trial in range(100):
        rng=random.Random(trial)
        left=set(island)
        for r in range(1,20):
            if r<=2:continue
            removed=set()
            for step in range(min(3,len(left))):
                far=max(distance(p,c) for p in left)
                candidates=sorted(p for p in left if distance(p,c)==far)
                rng.shuffle(candidates)
                chosen=next((p for p in candidates if reachable(c,(left-{p})|{c})==(left-{p})|{c}),None)
                assert chosen is not None, "No connected farthest candidate"
                left.remove(chosen);removed.add(chosen)
            assert all(distance(a,c)>=distance(b,c) for a in removed for b in left)
            if left:assert reachable(c,left|{c})==left|{c}
        assert not left
    print("PASS variant",i+1,"100 seeds, 49 island tiles, 17 collapse phases")
