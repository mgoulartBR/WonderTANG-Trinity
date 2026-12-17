"""Independent exhaustive lane-address and bit-basis comparison with v50."""
import random

MASK=0xffffffff
def old(buf,p,shift,prev,write=True):
    word=0
    for i in range(16):
        word=(word<<2)|((buf>>(2*((p+i)&31)))&3)
    aligned=word>>(2*shift)
    valid=MASK>>(2*shift) if write else 0
    return (prev&~valid)|(aligned&valid)

def new(buf,p,shift,prev,write=True):
    # Select the same bank as in RTL before rotating.
    physical=0
    for j in range(16):
        bank=(p>>4)^(j<(p&15))
        physical |= ((buf>>(2*(j+16*bank)))&3)<<(2*j)
    rot=(p-shift)&15
    for k in range(4):
        if rot & (1<<k):
            n=2<<k
            physical=((physical>>n)|(physical<<(32-n)))&MASK
    word=0
    for j in range(16):
        word=(word<<2)|((physical>>(2*j))&3)
    valid=MASK>>(2*shift) if write else 0
    return (prev&~valid)|(word&valid)

checks=0
for p in range(32):
    for shift in range(16):
        # Every bit basis of the 64-bit input + 32-bit held output.
        for bit in range(96):
            buf=1<<bit if bit<64 else 0
            prev=1<<(bit-64) if bit>=64 else 0
            assert old(buf,p,shift,prev)==new(buf,p,shift,prev),(p,shift,bit)
            checks+=1
rng=random.Random(5100)
for _ in range(100000):
    args=(rng.getrandbits(64),rng.randrange(32),rng.randrange(16),
          rng.getrandbits(32),bool(rng.getrandbits(1)))
    assert old(*args)==new(*args),args
    checks+=1
print(f'PASS FUSED_FIFO_MODEL cases={checks} pointer_shift_pairs=512')
