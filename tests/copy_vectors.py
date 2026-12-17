#!/usr/bin/env python3
"""Cycle-level independent model of parallel slot copies vs deferred banks.
Not a full T9990_SPRITE simulation. Legal copy stream: each bank >=4 clocks apart."""
from pathlib import Path
import random
rng=random.Random(9968999010)
M=(1<<64)-1
# slot tuple: (pattern,x,priority,palette,valid)
zero=(0,0,1,0,False)
def slot(p,x,pri,sc,v):return (p,x,pri,sc,v)
def evaluate(s,cursor,which,csp):
    pat,x,pri,sc,v=s
    if not v or (cursor and which>=2):return None,s
    area=x<(32 if cursor else 16)
    color=None
    if area:
        if cursor:
            if pat>>63 and (sc or pri&2):
                color=(256 if sc==0 and pri&2 else 0)+(pri&1)*64+csp*4+sc
        elif (pat>>60) and not pri&1:
            color=pri*64+sc*16+(pat>>60)
    return color,((pat<<(1 if cursor else 4))&M if area else pat,(x-1)&1023,pri,sc,v)
gold=[zero]*16
# Independent dual-storage schedule, with copy-only and work-only writes.
work=[zero]*16; copies=[zero]*16; own=[False]*16
own_snap=[False]*16; valid_snap=[False]*16; dirty=[False]*16
dual_group=0; dual_busy=False; dual_acc=None; dual_mode=0; dual_csp=0
dual_flush=0; max_age=0; load_age=[None]*16
last_slot=[-100]*16
mem=[zero]*16
pend=[None]*4
epoch=0; phase=-1; snap=[False]*16; mode=0; csp_hold=0
ref_pending=None; acc=None
cycle=0; dots=0; loads=0; overlap=0; queues=0; forwards=0; late=0
last_load=[-100]*4
Path('tests').mkdir(exist_ok=True)
out=Path('tests/copy_vectors.txt').open('w')
def tick(start=False, load=None, cursor=0,csp=0):
    global cycle,dots,loads,overlap,queues,forwards,late,epoch,phase,mode,csp_hold,acc,snap,ref_pending
    global own_snap,valid_snap,dirty,dual_group,dual_busy,dual_acc,dual_mode,dual_csp,dual_flush,max_age
    assert not start or phase==-1
    if load is not None:
        i,data=load
        assert cycle-last_load[i%4]>=4
        assert cycle-last_slot[i]>=16, ('slot cadence',cycle,i)
        last_slot[i]=cycle;last_load[i%4]=cycle;loads+=1
        if phase!=-1 or start:overlap+=1
    # Gold: every slot advances at DCLK, then copy wins at that very edge.
    if start:
        dots+=1; colors=[]
        for i,s in enumerate(gold):
            c,gold[i]=evaluate(s,cursor,i,csp)
            if c is not None:colors.append(c)
        ref_pending=colors[0] if colors else 64+256*cursor
    if load is not None:gold[load[0]]=load[1]
    # Banked: four successive rows; pending entries carry launch epoch.
    if start:
        epoch^=1;phase=0;mode=cursor;csp_hold=csp
        snap=[(pend[i%4][1][4] if pend[i%4] is not None and pend[i%4][0]==i else mem[i][4]) for i in range(16)]
        acc=None
    active=phase>=0
    row=phase if active else 0
    for b in range(4):
        target=4*row+b
        p=pend[b]
        incoming=load is not None and load[0]%4==b
        match=p is not None and p[0]==target
        old=match and p[2]!=epoch
        direct=incoming and ((load[0]==target) if active else (p is None or load[0]==p[0]))
        drain=p is not None and (not active or match)
        queue=incoming and not direct
        assert not (queue and p is not None and not drain), ('overflow',cycle,b,phase,load,p)
        if active:
            s=p[1] if old else mem[target]
            s=s[:4]+(snap[target],)
            c,n=evaluate(s,mode,target,csp_hold)
            advance=s[4] and (not mode or target<2)
            if c is not None and acc is None:acc=c
            if old:forwards+=1
            if match and not old:late+=1
        else:advance=False;n=None
        if direct:mem[load[0]]=load[1]
        elif drain:
            mem[p[0]]=n if active and old and advance else p[1]
        elif advance:mem[target]=n
        if queue:
            pend[b]=(load[0],load[1],epoch);queues+=1
        elif drain:pend[b]=None
    done=active and row==3
    result=0
    if done:
        result=acc if acc is not None else 64+256*mode
        assert result==ref_pending,(cycle,result,ref_pending)
        phase=-1
    elif active:phase+=1
    if phase==-1:
        for i in range(16):
            p=pend[i%4]
            actual=p[1] if p and p[0]==i else mem[i]
            # Invalid data is never rendered; when valid, state must agree.
            assert actual[4]==gold[i][4],('valid',cycle,i,actual,gold[i])
            if actual[4]:assert actual==gold[i],('slot',cycle,i,actual,gold[i])
    # Parallel writes to copy store and work store; old owner snapshot
    # is used for all groups of the current dot.
    assert not start or not dual_busy
    dstep=dual_busy or start
    drow=0 if start else dual_group
    if start:
        own_snap=own.copy()
        valid_snap=[(copies[i] if own[i] else work[i])[4] for i in range(16)]
        dirty=[False]*16;dual_acc=None;dual_mode=cursor;dual_csp=csp
    if load:
        li=load[0]
        assert not (dstep and own_snap[li] and not dirty[li] and li//4>drow), ('alias',cycle,li)
    for b in range(4):
        j=4*drow+b
        src_copy=own_snap[j] if dstep else own[j]
        st=copies[j] if src_copy else work[j]
        if dstep:
            col,ns=evaluate(st[:4]+(valid_snap[j],),dual_mode,j,dual_csp)
            if col is not None and dual_acc is None:dual_acc=col
            advance=valid_snap[j] and (not dual_mode or j<2)
        else:
            advance=False;ns=st
        clear=src_copy and (not dstep or not dirty[j])
        if advance or clear:work[j]=ns
        if clear:
            own[j]=False;dual_flush+=1
            if load_age[j] is not None:max_age=max(max_age,cycle-load_age[j]);load_age[j]=None
    if load:
        li,ls=load
        copies[li]=ls;own[li]=True;load_age[li]=cycle
        if dstep:dirty[li]=True
    if dstep:
        if drow==3:
            assert done
            assert result==(dual_acc if dual_acc is not None else 64+256*dual_mode), ('dual pixel',cycle)
            dual_busy=False;dual_group=0
        else:
            dual_busy=True;dual_group=drow+1
    else:dual_group=(dual_group+1)%4
    if not dual_busy:
        for j in range(16):
            actual=copies[j] if own[j] else work[j]
            assert actual[4]==gold[j][4]
            if actual[4]:assert actual==gold[j],('dual state',cycle,j,actual,gold[j])
    i,data=load if load else (0,zero)
    pat,x,pri,sc,v=data
    payload=pat|(x<<64)|(pri<<74)|(sc<<76)
    out.write(f'{int(start):x} {int(load is not None):x} {cursor:x} {i:x} {csp:x} {int(v):x} {payload:020x} {int(done):x} {result:03x}\n')
    cycle+=1
def random_slot():
    return slot(rng.choice([0,M,rng.getrandbits(64)]),rng.choice([0,1,2,15,16,31,32,1023,rng.randrange(1024)]),rng.randrange(4),rng.randrange(4),bool(rng.randrange(2)))
# Phase swept bursts, including uninterrupted copy + fastest possible dots.
for gap in [4,5,7,8,10,15,20]:
 for offset in range(gap):
    for k in range(80):
        i=k-offset
        load=(i%16,random_slot()) if 0<=i<48 else None
        tick(k%gap==0,load,rng.randrange(2),rng.randrange(16))
    while phase!=-1:tick()
    for _ in range(4):tick()
# Directed offset saturation, both cursor and sprite stepping and X wrap.
# All lanes are valid with nonempty patterns and start within/outside area.
for i in range(16):
    tick(False,(i,slot(M ^ (1<<i),i*2,0,1,True)))
for k in range(4200):
    tick(k%4==0,None,int((k//4)%3==0),9)
while phase!=-1:tick()
for _ in range(4):tick()
# Multiple replacements across long idle intervals, followed by a
# launch with a simultaneous new load before other groups are read.
for block in range(12):
    for k in range(48):
        tick(False,(k%16,random_slot()))
    for k in range(20):
        tick(k%4==0,(k%16,random_slot()) if k<16 else None,int(block%2),block)
    while phase!=-1:tick()
    for _ in range(16):tick()
# Randomly alternating dot cadence and back-to-back copy blocks.
nextdot=cycle; remain=0;i=0
for _ in range(100000):
    st=cycle>=nextdot
    if st:nextdot=cycle+rng.choice([4,4,4,5,7,8,10,15])
    if remain==0 and rng.randrange(8)==0 and all(cycle-t>=4 for t in last_load):
        remain=rng.randrange(1,5)*16;i=0
    load=None
    if remain:
        load=(i%16,random_slot());i+=1;remain-=1
    tick(st,load,rng.randrange(2),rng.randrange(16))
while phase!=-1:tick()
for _ in range(4):tick()
out.close()
print(f'PASS dual-store: {dual_flush} copy flushes; max observed flush delay {max_age} clocks.')
print(f'PASS copy-model: {cycle} clocks; {dots} dots; {loads} loads; {overlap} concurrent loads; {queues} queued; {forwards} forwarded; {late} late loads.')
