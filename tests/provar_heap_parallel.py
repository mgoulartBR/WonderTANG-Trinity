#!/usr/bin/env python3
import random
r=random.Random(48)
def rank(e):
    z,face,level=e
    return z,-face
def old(a,b,x,valid):
    second=valid and rank(b)>rank(a)
    best=b if second else a
    return rank(best)>rank(x),second,best
def new(a,b,x,valid):
    first=rank(a)>rank(x)
    second=valid and rank(b)>rank(a)
    move=first or (valid and rank(b)>rank(x))
    return move,second,b if second else a
def entry():
    return r.randrange(-131072,131072),r.randrange(1024),r.randrange(8)
for i in range(500000):
    a,b,x=entry(),entry(),entry()
    if i%4==0:b=(a[0],b[1],b[2])
    if i%7==0:x=(a[0],x[1],x[2])
    if i%13==0:x=(a[0],a[1],x[2])
    valid=bool(i&1)
    assert old(a,b,x,valid)==new(a,b,x,valid)
print('PASS HEAP_PARALLEL_MODEL cases=500000')
# Discrete half-clock model. Source and destination sample old values
# on coincident edges; engine ph 0 or 1 relative to fast rising edge.
for phase in range(2):
    req=half=seen=ack=ack1=ackseen=pend=strobe=busy=0
    a_data=half_data=e_data=0
    accepted=completed=0
    shadow=value=0
    queue=[]
    waits=[]; last_accept=0
    for t in range(40000):
        rq,h,ss,ak,a1,asn,pd,st,bs,ad,hd,ed,v,sh=(req,half,seen,ack,ack1,ackseen,pend,strobe,busy,a_data,half_data,e_data,value,shadow)
        if t%2==0:
            ack1=ak
            if not bs:
                assert v==sh
                req=1-rq;busy=1;a_data=r.randrange(256);queue.append(a_data);accepted+=1;last_accept=t
            elif a1!=asn:
                ackseen=a1;busy=0;waits.append((t-last_accept)//2)
        else:
            half=rq;half_data=ad
        if t%4==phase:
            shadow=v;pend=st;strobe=0
            if h!=ss:seen=h;strobe=1;e_data=hd
            if st:
                assert queue.pop(0)==ed
                completed+=1;value=v+1
            if pd:ack=1-ak
        assert 0<=accepted-completed<=1
    assert completed>2000
    print(f'PASS HALF_REQUEST_MODEL phase={phase} accepted={accepted} completed={completed} max_wait={max(waits)}')
# Destination fast-clock half-edge register for return command stream.
# Worst case: a new command every engine cycle, including arbitrary gaps.
for phase in range(4):
    toggle=half=seen=0
    data=half_data=0
    expected=[];count=0;sent=0
    for t in range(40000):
        old_t,old_h,old_s,old_d,old_hd=toggle,half,seen,data,half_data
        if t%4==phase and t<39980 and r.randrange(5)!=0:
            toggle=1-old_t;data=r.randrange(1<<14);expected.append(data);sent+=1
        if t%2==1:half=old_t;half_data=old_d
        if t%2==0 and old_h!=old_s:
            seen=old_h
            assert expected and expected.pop(0)==old_hd,(phase,t)
            count+=1
    assert not expected and count==sent
    print(f'PASS HALF_COMMAND_MODEL phase={phase} sent={sent} received={count}')
