"""Logical toggle retiming, with simultaneous events using pre-edge values.
Not an electrical CDC proof; phase and hold remain STA obligations."""
for phase in range(4):
    src=half=old=fast=old_seen=new_seen=0
    changes=[]; old_events=[]; new_events=[]
    for t in range(40000):
        s,h,o,f=src,half,old,fast
        # one source update every 16 half-periods; stable until acknowledged
        if t<39984 and t%16==phase:
            src^=1; changes.append(t)
        if t%2:
            half=s
        else:
            old=s; fast=h
            if o!=old_seen:
                old_seen=o; old_events.append(t)
            if f!=new_seen:
                new_seen=f; new_events.append(t)
    assert len(old_events)==len(new_events)==len(changes)
    assert all(0<=a-b<=2 for a,b in zip(new_events,old_events))
    print(f'PASS ACK_PHASE phase={phase} toggles={len(changes)} max_extra_fast_cycles={max(a-b for a,b in zip(new_events,old_events))//2}')
