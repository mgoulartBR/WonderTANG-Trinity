"""Equivalence of legal sprite sequencer states and window/head selection.
No timing claims; the RTL copy test additionally compares visible pixels.
"""
import random
r=random.Random(58)
checks=0
group=0
busy=False
for _ in range(100000):
    start=r.randrange(2)
    launch=start and not busy
    old=(int((not busy and not start) or (busy and group==3)),
         int(launch),int(busy and group==1),int(busy and group==2))
    idle=group==0
    new=(int((idle and not start) or group==3),int(idle and start),
         int(group==1),int(group==2))
    assert old==new and sum(new)==1
    pre_row=(((group>>1)^(group&1))<<1) | (start if idle else int(not(group&1)))
    assert pre_row==new.index(1)
    for fresh in (0,1):
        for bypass in (0,1):
            pattern=r.getrandbits(64)
            payload=r.getrandbits(64)
            offset=r.randrange(128)
            old_window=((pattern<<4)>>((15-((offset>>2)&15))*4))&255
            old_window=(payload>>56) if bypass else (pattern>>56) if fresh else old_window
            idx=0 if fresh else ((offset>>2)&15)
            mask=1<<idx
            new_window=sum(((pattern<<4)>>((15-i)*4))&255 for i in range(16) if mask>>i&1)
            new_window=payload>>56 if bypass else new_window
            assert old_window==new_window
            checks+=1
    if r.randrange(128)==0: group=0; busy=False
    elif launch: group=1; busy=True
    elif busy:
        group=(group+1)&3
        busy=group!=0
    assert busy==(group!=0)
print(f'PASS HEAD_SELECT state_cycles=100000 windows={checks}')
