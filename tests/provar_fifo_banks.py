import random
rng=random.Random(3820)
for ptr in range(32):
    for lane in range(16):
        dest=(ptr+lane)%32
        j=dest%16
        bank=(ptr>>4)^(j<(ptr&15))
        assert dest==16*bank+j
        # Check inverse: selected physical lane and bank for read.
        assert ((ptr+lane)&31)==j+16*bank
for _ in range(100000):
    ptr=rng.randrange(32)
    mask=rng.randrange(65536)
    payload=[rng.randrange(4) for _ in range(16)]
    before=[rng.randrange(4) for _ in range(32)]
    gold=before[:]; cand=before[:]
    for lane in range(16):
        if mask>>lane&1: gold[(ptr+lane)%32]=payload[lane]
    for j in range(16):
        lane=(j-(ptr&15))&15
        bank=(ptr>>4)^(j<(ptr&15))
        if mask>>lane&1: cand[j+16*bank]=payload[lane]
    assert gold==cand
    r=rng.randrange(32)
    intermediate=[cand[j+16*((r>>4)^(j<(r&15)))] for j in range(16)]
    assert [gold[(r+i)%32] for i in range(16)]==[intermediate[(r+i)&15] for i in range(16)]
print('PASS FIFO_BANK_MODEL positions=512 random=100000')
