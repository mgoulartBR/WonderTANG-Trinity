for width,period,total in [(284,16,342),(384,12,456),(568,8,684),(768,6,912)]:
    assert period*total==5472
    index=residue=0
    seen=set()
    for x in range(800):
        assert index==x*width//800,(width,x,index)
        seen.add(index)
        residue+=width
        if residue>=800:
            residue-=800
            index+=1
    assert len(seen)==width and index==width
    print(f'PASS VIDEO_DDA_MODEL width={width} distinct={len(seen)} output=800')
