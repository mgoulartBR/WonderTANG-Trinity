from random import Random
r=Random(64001)
def check(pattern,off,fresh,bypass,payload):
    idx=0 if fresh else (off>>2)&15
    padded=pattern<<4
    old=(padded>>((15-idx)*4))&255
    if bypass:old=payload>>56
    raw_idx=(off>>2)&15
    coarse=1<<(raw_idx>>2)
    fine=1<<(raw_idx&3)
    block=0
    for g in range(4):
        if coarse>>g&1:block|=(padded>>(48-16*g))&0xfffff
    # Values sampled simultaneously at prefetch edge.
    block_q=block
    fine_q=fine
    initial_window_q=(payload if bypass else pattern)>>56
    selected_fresh=bool(bypass or fresh)
    fine_window=0
    for k in range(4):
        if fine_q>>k&1:fine_window|=(block_q>>(12-4*k))&255
    new=initial_window_q if selected_fresh else fine_window
    assert old==new,(pattern,off,fresh,bypass,old,new)
for p in [0,(1<<64)-1,0x0123456789abcdef]+[1<<i for i in range(64)]:
    for off in range(128):
        for f in range(2):
            for b in range(2):check(p,off,f,b,~p&((1<<64)-1))
for _ in range(200000):
    check(r.getrandbits(64),r.randrange(128),r.randrange(2),r.randrange(2),r.getrandbits(64))
print("PASS SPLIT_WINDOW model comparisons=234304")
