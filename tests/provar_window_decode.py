"""Check bit-exact indexed window vs stored one-hot select, including wrap.
This is not an RTL simulation or a timing proof.
"""
import random
r=random.Random(57)
def original(pattern,off):
    return ((pattern<<4) >> ((15-((off>>2)&15))*4)) & 255
def decoded(pattern,sel):
    padded=pattern<<4
    return sum(((padded >> ((15-i)*4)) & 255) for i in range(16) if sel>>i&1)
checks=0
patterns=[0,(1<<64)-1,0x123456789abcdef0]+[1<<i for i in range(64)]
for pattern in patterns:
    for off in range(128):
        sel=1<<((off>>2)&15)
        assert original(pattern,off)==decoded(pattern,sel)
        checks+=1
off=[0]*16
sel=[1]*16
for _ in range(100000):
    slot=r.randrange(16)
    fresh=r.randrange(4)==0
    advance=r.randrange(2)
    area=r.randrange(2)
    cursor=r.randrange(2)
    pattern=r.getrandbits(64)
    current=0 if fresh else off[slot]
    mask=1 if fresh else sel[slot]
    assert decoded(pattern,mask)==original(pattern,current)
    if advance or fresh:
        nxt=(current+(1 if cursor else 4))&127 if advance and area and not current&64 else current
        off[slot]=nxt
        sel[slot]=1<<((nxt>>2)&15)
    checks+=1
print(f'PASS WINDOW_DECODE checks={checks}')
