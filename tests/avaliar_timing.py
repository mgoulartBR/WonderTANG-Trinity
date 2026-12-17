# v79: aceita um PnR somente se: Fmax principal >= 85.5, Geo3D >= 42.75,
# e os unicos endpoints negativos (setup/hold/recovery/removal) forem os
# 4 RESET dos OSER10 lancados por u_dvi_quiet (liberacao com clock parado).
import re,sys
from pathlib import Path
d=Path(sys.argv[1]); f=list(d.glob('**/budget.tr'))
if not f: print("TIMING_FAIL sem budget.tr"); sys.exit(1)
s=f[0].read_text(errors='replace')
fm={}
for m in re.finditer(r'^\s*\d+\s+(clk85m|clk42g)\s+([\d.]+)\(MHz\)\s+([\d.]+)\(MHz\)',s,re.M):
    fm[m.group(1)]=(float(m.group(2)),float(m.group(3)))
row=re.compile(r'^\s*\d+\s+(-\d+\.\d+)\s+(\S+)\s+(\S+)\s+(\S+:\[[RF]\])\s+(\S+:\[[RF]\])\s',re.M)
neg={(m.group(2),m.group(3),m.group(4),m.group(5)):float(m.group(1)) for m in row.finditer(s)}
ok_gated=lambda k:'u_dvi_quiet/dvi_rst_n' in k[0] and 'OSER10' in k[1] and k[1].endswith('/RESET')
other={k:v for k,v in neg.items() if not ok_gated(k)}
probs=[]
for c in ('clk85m','clk42g'):
    if c not in fm: probs.append(f'{c} sem Fmax')
    elif fm[c][1]<fm[c][0]: probs.append(f'{c} {fm[c][1]:.3f}<{fm[c][0]:.3f} MHz')
if other: probs.append(f'{len(set(k[1] for k in other))} endpoints negativos fora do reset gated (pior {min(other.values()):+.3f})')
fmax=" ".join(f"{c}={fm[c][1]:.3f}" for c in fm)
worst=min(other.values()) if other else 0.0
print(("TIMING_OK " if not probs else "TIMING_FAIL ")+fmax+f" worst_other={worst:+.3f} gated_neg={len(neg)-len(other)}"+("" if not probs else " | "+"; ".join(probs)))
for k,v in sorted(other.items(),key=lambda x:x[1])[:5]: print(f"  {v:+.3f} {k[0]} -> {k[1]} {k[2]}->{k[3]}")
sys.exit(0 if not probs else 1)
