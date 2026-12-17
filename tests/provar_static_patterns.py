#!/usr/bin/env python3
import random
r=random.Random(44044)
MASK=(1<<64)-1
def top(p,o):
    if o>=64:return 0
    pad=p<<4
    window=(pad>>((15-(o>>2))*4))&255
    return (window>>(4-(o&3)))&15
N=0
# Exhaust all offsets for walking bits and extreme patterns.
for p in [0,MASK,0xaaaaaaaaaaaaaaaa,0x5555555555555555]+[1<<b for b in range(64)]:
    for o in range(68):
        assert top(p,o)==(((p<<o)&MASK)>>60)
        N+=1
# Arbitrary copy/advance/clear controls, including offset exhaustion and X wrap.
for i in range(100000):
    p=r.getrandbits(64); o=r.randrange(68); x=r.randrange(1024)
    copy=r.getrandbits(64); cx=r.randrange(1024)
    owner=bool(r.getrandbits(1)); advance=bool(r.getrandbits(1)); clear=owner and bool(r.getrandbits(1)); cursor=bool(r.getrandbits(1))
    raw=p; old=(p<<o)&MASK
    src,off,pos=(copy,0,cx) if owner else (raw,o,x)
    expect=copy if owner else old
    assert top(src,off)==expect>>60
    area=pos<(32 if cursor else 16)
    shift=advance and area
    newpos=(pos-1)&1023 if advance else pos
    newoff=off+(1 if cursor else 4) if shift and off<64 else off
    wr=advance or clear
    if wr:
        gold=((expect<<(1 if cursor else 4))&MASK) if shift else expect
        nw=src if owner else raw
        assert ((nw<<newoff)&MASK)==gold
        assert newpos==(pos-int(advance))&1023
    else:
        assert ((raw<<o)&MASK)==old
    N+=1
# Long dot streams with mixed modes and no reload, including wrap of X.
for j in range(100):
    p=r.getrandbits(64); old=p; off=0;x=r.randrange(1024)
    for k in range(1200):
        cursor=bool(r.getrandbits(1)); area=x<(32 if cursor else 16)
        assert top(p,off)==old>>60
        if area:
            old=(old<<(1 if cursor else 4))&MASK
            if off<64:off+=1 if cursor else 4
        x=(x-1)&1023; N+=1
print(f'PASS STATIC_PATTERNS_MODEL checks={N}')
