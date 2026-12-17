#!/usr/bin/env python3
# Discrete edge model of the request/pointer/shadow/ack pipeline.
# Check both relative phases with simultaneous nonblocking semantics.
for phase in (0,1):
    req=seen=ack=ack1=ackseen=pending=strobe=busy=0
    value=0
    shadow=0
    accepted=0
    completed=0
    for t in range(10000):
        old=(req,seen,ack,ack1,ackseen,pending,strobe,busy,value,shadow)
        rq,ss,ak,a1,as_,pd,st,bs,v,sh=old
        # Continuously offer a request on the fast bus. Each strobe models
        # a mutation of read pointer/register contents; ack must not unblock
        # another acceptance until its new value is in the engine shadow.
        ack1=ak
        if not bs:
            assert sh==v,(phase,t,v,sh)
            req=1-rq;busy=1;accepted+=1
        elif a1!=as_:
            ackseen=a1;busy=0
        if t%2==phase:
            shadow=v
            pending=st
            strobe=0
            if rq!=ss:
                seen=rq;strobe=1
            if st:
                value=v+1;completed+=1
            if pd:
                ack=1-ak
    assert accepted-completed in (0,1)
    print(f"PASS GEO_BRIDGE_MODEL phase={phase} accepted={accepted} completed={completed}")
