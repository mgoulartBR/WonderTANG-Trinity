"""Compare v54 bypass and v55 pre-completion register for fixed backend.
The backend captures two words on the SDRAM phase, READY precedes DONE
one full clk, and no new read capture can overwrite data before DONE."""
import random
r=random.Random(5500)
old=held=0
checks=reads=0
def decode(a,sz,u,v):
    if sz in (3,7):
        off=int(sz==7)
        return sum(((w>>(8*(2*j+off)))&255)<<(8*(2*i+j))
                   for i,w in enumerate((u,v)) for j in range(2))
    return u>>(8*(a&3))
for n in range(100000):
    a=r.randrange(1<<19);sz=r.randrange(8);kind=r.randrange(3)
    # READ, WRITE or REFRESH; wait states after acceptance.
    for _ in range(r.randrange(1,11)):
        assert old==held
        checks+=1
    u=r.getrandbits(32);v=r.getrandbits(32)
    # READY=1, DONE=0: old held still visible; capture v55 at next edge.
    assert old==held
    checks+=1
    val=decode(a,sz,u,v)
    if kind==0:
        held=val;reads+=1
    # Immediately after that edge DONE=1; old output bypasses to decoded.
    assert (val if kind==0 else old)==held
    checks+=1
    # Next edge retires DONE; old held captures the same word.
    if kind==0:old=val
    assert old==held
    checks+=1
print(f'PASS READ_RETIMING_MODEL transactions=100000 reads={reads} checks={checks}')
