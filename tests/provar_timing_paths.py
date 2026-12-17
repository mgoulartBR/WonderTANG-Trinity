#!/usr/bin/env python3
"""Check exact field-write semantics and signed interval identities."""
import random
from itertools import product
rng=random.Random(39101)
M=(1<<64)-1
for advance,clear,use_copy,mode in product((False,True),repeat=4):
    if clear and not use_copy: continue
    for x in [0,1,15,16,17,31,32,33,511,1023]+[rng.randrange(1024) for _ in range(1000)]:
        work=(rng.randrange(16),rng.randrange(1024),rng.getrandbits(64))
        copy=(rng.randrange(16),x,rng.getrandbits(64))
        if not use_copy: work=(work[0],x,work[2])
        meta,pos,pat=copy if use_copy else work
        area=pos<(32 if mode else 16)
        shifted=(pat<<(1 if mode else 4))&M
        wr=advance or clear
        gold=(meta,(pos-1)&1023,shifted if area else pat) if wr and advance else (meta,pos,pat) if wr else work
        save=use_copy and wr
        shift=advance and area
        new=(meta if save else work[0],
             (pos if save and not advance else (pos-1)&1023) if advance or save else work[1],
             (pat if save and not shift else shifted) if shift or save else work[2])
        assert gold==new,(advance,clear,use_copy,mode,x)
print("PASS SPRITE_FIELD_WRITES")
corners=[-65536,-32768,-1,0,1,15,16,31,32,211,1023,32767,65535]
def check(a,b,c):
    assert (max(a,0)>min(b,c)) == (a>b or a>c or b<0 or c<0)
    assert (min(a,b)<=c<=max(a,b)) == ((a<=c<=b) or (b<=c<=a))
for a,b,c in product(corners,repeat=3):check(a,b,c)
for _ in range(100000):check(*(rng.randrange(-65536,65536) for _ in range(3)))
print("PASS GEO_INTERVAL_MODEL")
