import random
from itertools import product
r=random.Random(41)
M=(1<<32)-1
for mode,shift,pos,tp in product(range(4),range(16),range(32),range(2)):
    size=2<<mode
    for pattern in [0,M,1<<(pos%32),r.getrandbits(32),r.getrandbits(32)&r.getrandbits(32)]:
        wd=pattern
        idx=pos% (32//size)
        gold=(wd>>(32-size*(idx+1)))&((1<<size)-1)
        lane=(pos<<mode)&15
        x=wd
        for k,w in [(3,16),(2,8),(1,4),(0,2)]:
            x=(x if lane>>k&1 else x>>w)&((1<<w)-1)
            if w==size:break
        assert x==gold
        mask=r.getrandbits(32);src=pattern&mask;op=r.getrandbits(32);dst=r.getrandbits(32)
        oldmask=mask
        if tp:
            oldmask=0
            for p in range(0,32,size):
                pixmask=((1<<size)-1)<<p
                if src&pixmask:oldmask|=pixmask
        newmask=mask if not tp else sum(3<<(2*k) for k in range(16) if (src>>((2*k)//size*size))&((1<<size)-1))
        assert oldmask==newmask
        assert ((op&oldmask)|(dst&~oldmask))==((op&newmask)|(dst&~newmask))
        assert (wd<<2*shift)&M == ((wd & ((1<<(32-2*shift))-1))<<2*shift)
print("PASS COMPACT_BLIT_MODEL cases=20480")
