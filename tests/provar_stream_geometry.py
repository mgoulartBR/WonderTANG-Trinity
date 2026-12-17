#!/usr/bin/env python3
import random
r=random.Random(43043)
def sign(n,w):
    n &= (1<<w)-1
    return n-(1<<w) if n & (1<<(w-1)) else n
def sat16(n):return max(-32768,min(32767,n))
for i in range(100000):
    zs=[r.randrange(-32768,32768) for _ in range(4)]
    ys=[r.randrange(-32768,32768) for _ in range(4)]
    fs=[r.randrange(8) for _ in range(4)]
    if i%11==0:zs=[-32768]*4
    if i%13==0:zs=[32767]*4
    lo=hi=ys[0]; z=zs[0]; bad=bool(fs[0])
    for y,d,f in zip(ys[1:],zs[1:],fs[1:]):
        lo=min(lo,y);hi=max(hi,y);z=sign(z+d,18);bad |= bool(f)
    assert (lo,hi,z,bad)==(min(ys),max(ys),sum(zs),any(fs))
    rem=r.randrange(1<<18); den=r.randrange(1<<17)
    diff=(rem-den)&((1<<19)-1)
    assert (not bool(diff>>18))==(rem>=den)
    assert diff&((1<<18)-1)==(rem-den)&((1<<18)-1)
    center=r.randrange(-32768,32768); q=r.randrange(65536)
    for axis in (0,1):
        for negative in (0,1):
            old=sat16(center+(-q if axis^negative else q))
            sub=axis^negative
            new=sat16(sign(center+(q^(((1<<18)-1) if sub else 0))+sub,18))
            assert old==new
print('PASS STREAM_GEOMETRY_MODEL cases=100000 projection=400000')
