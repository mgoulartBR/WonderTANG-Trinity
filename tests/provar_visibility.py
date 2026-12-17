#!/usr/bin/env python3
"""Bit-exact predicate comparisons and reachable SDRAM READY invariant."""
import random
r=random.Random(47)
def original(a,b,phase,sy,py,mode,nonr,size,mag,sm2):
    attr=a if phase&2 else b
    y=attr & (1023 if mode else 255)
    my=(attr>>16)&255
    pix=sy if nonr else py
    dy=((pix | ((pix&256)<<1))-y)&1023
    inv=(bool(dy>>8) if my==0 else my<=dy) if mode else bool((dy&255)>>(3+size+mag))
    return inv,y==(216 if mode or sm2 else 208), (dy&255) if mode else ((dy>>mag)&15)
def candidate(a,b,phase,sy,py,mode,nonr,size,mag,sm2):
    pix=sy if nonr else py
    pix=(pix | ((pix&256)<<1))
    result=[]
    for attr in (a,b):
        y=(attr&255) | ((attr&768) if mode else 0)
        dy=(pix-y)%1024
        my=(attr>>16)&255
        if mode:
            end=y+(my or 256)
            ge=pix>=y
            lt=pix<(end&1023)
            inv=not ((ge or lt) if end>=1024 else (ge and lt))
        elif not size and not mag: inv=bool(dy&248)
        elif not size or not mag: inv=bool(dy&240)
        else: inv=bool(dy&224)
        result.append((inv,y==(216 if mode or sm2 else 208),dy&255 if mode else ((dy>>1)&15 if mag else dy&15)))
    return result[0 if phase&2 else 1]
for i in range(300000):
    args=(r.getrandbits(32),r.getrandbits(32),r.randrange(8),r.randrange(512),r.randrange(256),*(r.randrange(2) for _ in range(5)))
    assert original(*args)==candidate(*args),(i,args)
# Exhaust every origin/height pair and both sides of each boundary,
# plus an interior and an exterior point. Include all modulo wraps.
range_checks=0
for y in range(1024):
    for h in range(256):
        length=h or 256
        end=y+length
        for pix in (y-1,y,y+1,end-1,end,end+1):
            pix &= 1023
            gold=((pix-y)&1023)<length
            ge=pix>=y
            lt=pix<(end&1023)
            assert gold==((ge or lt) if end>=1024 else (ge and lt)),(y,h,pix)
            range_checks+=1
print(f'PASS CIRCULAR_RANGE_MODEL boundary_cases={range_checks}')
# Reachable (state, initialized, do_main, registered_ready) over all
# abstract input combinations, including reset and arbitrary timer end.
seen={(0,0,0,0)}; frontier=list(seen); edges=0
while frontier:
    st,init,do,ready=frontier.pop()
    assert ready==bool(init and st==10)
    for reset in (0,1):
      for end in (0,1):
       for req in (0,1):
        for refresh in (0,1):
         if not reset:n=(0,0,0,0)
         else:
          s=st; d=do; a=init or (st==9 and end)
          if st in (0,2,4,6,8):s=st+1
          elif st==10:s=11 if req else 10
          elif st==11:s=12;d=1
          elif st==14:s=18 if refresh else 15
          elif st in (17,22):s=10;d=0
          elif (not init and end) or (init and do):s=st+1
          rd=(st==9 and end) or (st==10 and not req) or st in (17,22)
          n=(s,int(a),int(d),int(rd))
         assert n[3]==bool(n[1] and n[0]==10),n
         if n not in seen:seen.add(n);frontier.append(n)
         edges+=1
print(f'PASS PARALLEL_VISIBILITY_MODEL cases=300000 ready_states={len(seen)} ready_edges={edges}')
