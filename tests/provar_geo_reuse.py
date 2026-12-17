#!/usr/bin/env python3
"""Deterministic arithmetic and cached clipping equivalence (not RTL simulation)."""
import random
r=random.Random(42042)
def signed(n,w):
    n &= (1<<w)-1
    return n-(1<<w) if n & (1<<(w-1)) else n
def sat18(n): return max(-131071,min(131071,n))
def code(p,w,h):
    x,y=p
    return (x<0) | ((x>=w)<<1) | ((y<0)<<2) | ((y>=h)<<3)
def clip_search(a,b,w,h,cached):
    ca,cb=code(a,w,h),code(b,w,h)
    if ca&cb:return ('culled',)
    if not ca:return ('inside',a)
    if not cb:return ('inside',b)
    lo,hi=a,b
    for i in range(16):
        mid=tuple((x+y)//2 for x,y in zip(lo,hi))
        cm=code(mid,w,h)
        if not cached:ca,cb=code(lo,w,h),code(hi,w,h)
        if not cm:return ('inside',mid)
        if ca&cm:lo=mid;ca=cm
        elif cm&cb:hi=mid;cb=cm
        else:return ('skip',)
    return ('skip',)
def key(z,i):return (((z & ((1<<18)-1)) ^ (1<<17))<<10) | (i^1023)
for n in range(100000):
    z1,z2=(r.randrange(-131072,131072) for _ in range(2))
    i1,i2=(r.randrange(1024) for _ in range(2))
    if n%3==0:z2=z1
    if n%7==0:i2=i1
    assert ((z1>z2) or (z1==z2 and i1<i2))==(key(z1,i1)>key(z2,i2))
    light=shared=0
    for j in range(3):
        mp=r.randrange(-(1<<35),1<<35)
        light=signed(light+mp,36);shared=signed(shared+mp,38)
        assert light==signed(shared,36)
    assert sat18(light>>14)==sat18(signed(shared,36)>>14)
    u,v=(r.randrange(-(1<<19),1<<19) for _ in range(2))
    for sel in (0,1):
        assert signed((v if sel else u)+mp,36)==signed((u,v)[sel]+mp,36)
    w,h=r.randrange(1,513),r.randrange(1,1025)
    a,b=[tuple(r.randrange(-2048,2049) for _ in range(2)) for _ in range(2)]
    assert clip_search(a,b,w,h,False)==clip_search(a,b,w,h,True)
print("PASS GEO_REUSE_MODEL cases=100000 heap=100000 accumulator=300000 uv=200000 clip=100000")
