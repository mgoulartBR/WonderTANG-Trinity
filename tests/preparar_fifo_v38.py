from pathlib import Path
for src,name in [('referencia/t9990_blit_fifo_v37.sv','fifo_v37'),('rtl/tiny9990/t9990_blit_fifo.sv','fifo_v38')]:
    s=Path(src).read_text().replace('module T9990_BLIT_FIFO (','module '+name+' (')
    for i,k in enumerate(['2BPP','4BPP','8BPP','16BPP']):
        s=s.replace('T9990_REG::CLRM_'+k,"2'd"+str(i))
    Path('resultados/'+name+'.sv').write_text(s)
