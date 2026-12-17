#!/usr/bin/env python3
"""Independent cycle model of versioned stores + registered read controls.
Compare all completed dots to the parallel-reference expected vectors.
"""
from pathlib import Path
M=(1<<64)-1
def unpack(v):
    return v&M,(v>>64)&1023,(v>>74)&3,(v>>76)&3
def top(p,o):
    if o>=64:return 0
    w=((p<<4)>>((15-(o>>2))*4))&255
    return (w>>(4-(o&3)))&15
tags=[0]*16; fresh=[False]*16; mask=[False]*16
snap_tag=tags[:]; snap_fresh=fresh[:]; snap_mask=mask[:]
dirty=[False]*16
ram=[[(0,0,0,0)]*2 for _ in range(16)]
work=[(0,0)]*16
look=[(0,False,False)]*4
pref=[(0,0,0,0,0)]*4
busy=False; group=0; mode=0; csp=0; acc=None
count=dots=loads=checks=0
for line in Path('tests/copy_vectors.txt').read_text().splitlines():
    st,ld,cur,lane,cp,valid,payload,expected_done,expected=map(lambda a:int(a,16),line.split())
    assert not st or not busy
    launch=bool(st and not busy); step=busy or launch
    if launch: mode=cur;csp=cp;acc=None
    assert busy or group==0
    # Verify exact alignment of the registered look-ahead to the ideal view.
    view=(snap_tag,snap_fresh,snap_mask) if busy else (tags,fresh,mask)
    for b in range(4):
        k=4*group+b
        assert look[b]==tuple(v[k] for v in view),(count,k,look[b],view)
        t,f,v=look[b]
        pat,initial,pri,sc=ram[k][t]
        x,o=(initial,0) if f else work[k]
        window,px,po,pp,ps=pref[b]
        got=0 if po>=64 else (window>>(4-(po&3)))&15
        assert (got,px,po,pp,ps)==(top(pat,o),x,o,pri,sc),('window',count,k,pref[b])
        checks+=1
    # Prepare next read controls using PRE-edge values. A load to idle row
    # zero bypasses the live metadata update exactly as the RTL.
    nxt=[]
    pn=[]
    for b in range(4):
        if launch:
            j=4+b;nxt.append((tags[j],fresh[j],mask[j]))
        elif busy and group!=3:
            j=4*(group+1)+b;nxt.append((snap_tag[j],snap_fresh[j],snap_mask[j]))
        elif ld and lane==b:
            nxt.append((1-tags[b],True,bool(valid)))
        else:
            nxt.append((tags[b],fresh[b],mask[b]))
        # v53 one-hot decode, with independent v52 equivalence
        # check for all three metadata bits and row/bypass.
        rows=[(not busy and not st) or (busy and group==3),
              launch, busy and group==1, busy and group==2]
        assert sum(rows)==1
        row=int(rows[2] or rows[3])*2+int(rows[1] or rows[3])
        j=4*row+b
        def chosen(live,snap):
            return (int(rows[0] and live[b]) |
                    int(rows[1] and live[4+b]) |
                    int(rows[2] and snap[8+b]) |
                    int(rows[3] and snap[12+b]))
        read_tag=chosen(tags,snap_tag)
        read_fresh=chosen(fresh,snap_fresh)
        read_valid=chosen(mask,snap_mask)
        bypass=ld and lane==b and rows[0]
        old_advance=launch or (busy and group!=3)
        old_row=(group+1)&3 if old_advance else 0
        old_j=4*old_row+b
        snapshot=busy and group!=3
        assert row==old_row
        assert (read_tag,read_fresh,read_valid)==tuple(
            v[old_j] for v in ((snap_tag,snap_fresh,snap_mask)
                               if snapshot else (tags,fresh,mask)))
        assert bool(bypass)==bool(ld and lane==b and not old_advance)
        assert nxt[-1]==((1-tags[b],True,bool(valid)) if bypass
                        else (read_tag,read_fresh,read_valid))
        if bypass:
            pat,initial,pri,sc=unpack(payload)
            x,o=initial,0
        else:
            pat,initial,pri,sc=ram[j][read_tag]
            x,o=(initial,0) if read_fresh else work[j]
        win=((pat<<4)>>((15-((o&63)>>2))*4))&255
        pn.append((win,x,o,pri,sc))
    if launch:
        snap_tag=tags[:];snap_fresh=fresh[:];snap_mask=mask[:];dirty=[False]*16
    if ld and busy and lane//4>group:
        assert 1-tags[lane]!=snap_tag[lane],('alias',count,lane)
    if step:
        for b in range(4):
            k=group*4+b;t,f,v=look[b]
            win,x,o,pri,sc=pref[b]
            nib=0 if o>=64 else (win>>(4-(o&3)))&15
            advance=v and (not mode or k<2)
            area=x<(32 if mode else 16)
            hit=advance and area and ((bool(nib&8) and (sc or pri&2)) if mode else (nib!=0 and not pri&1))
            if hit and acc is None:
                acc=(int(sc==0 and bool(pri&2))*256+(pri&1)*64+csp*4+sc) if mode else pri*64+sc*16+nib
            if advance or f:
                no=o+(1 if mode else 4) if advance and area and o<64 else o
                work[k]=((x-1)&1023 if advance else x,no)
            if f and (not busy or not dirty[k]):fresh[k]=False
    if ld:
        tags[lane]^=1;ram[lane][tags[lane]]=unpack(payload)
        mask[lane]=bool(valid);fresh[lane]=True
        if step:dirty[lane]=True
        loads+=1
    look=nxt
    pref=pn
    done=step and group==3
    assert bool(expected_done)==done,(count,expected_done,done)
    if done:
        assert (acc if acc is not None else 64+256*mode)==expected,(count,acc,expected)
        dots+=1;busy=False;group=0
    elif step:
        busy=True;group+=1
    count+=1
print(f'PASS ROW_DECODE_MODEL cycles={count} dots={dots} loads={loads} prefetch_checks={checks}')
