from pathlib import Path
import re
for src,name in [('testes/fifo_original.sv','fifo_gold'),('rtl/tiny9990/t9990_blit_fifo.sv','fifo_opt')]:
 s=Path(src).read_text()
 s=s.replace('module T9990_BLIT_FIFO (','module '+name+' (')
 for i,k in enumerate(['2BPP','4BPP','8BPP','16BPP']):
  s=s.replace('T9990_REG::CLRM_'+k, "2'd"+str(i))
 # Normalize reset sensitivity for Yosys; test samples at CLK edges only.
 s=s.replace('always_ff @(posedge CLK or negedge RESET_n)','always_ff @(posedge CLK)')
 Path('testes/'+name+'.v').write_text(s)
