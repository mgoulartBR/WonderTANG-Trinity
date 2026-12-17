from pathlib import Path
import re,sys
root=Path(sys.argv[1])
files=list(root.glob('**/budget.tr'))
if not files:
    print("NO_TIMING_REPORT: PnR did not generate budget.tr")
    sys.exit(0)
s=files[0].read_text(errors='replace')
summary=s[s.index('Note:Core Timing Report'):] if 'Note:Core Timing Report' in s else s
for line in summary.splitlines():
    if any(x in line for x in ('<Setup Delay Model>','<Hold Delay Model>','<Numbers of Setup Violated Endpoints>','<Numbers of Hold Violated Endpoints>')):
        print(line.strip())
for line in summary.splitlines():
    if 'MHz' in line and re.search(r'^\s*\d+\s+clk(?:85m|42g)\s+\d',line):
        print(line.strip())
print("\n=== OSER10 RESET path tables ===")
kind=''
for line in summary.splitlines():
    if re.match(r'^3\.\d+\.\d+(?:\.\d+)? .*Table',line):
        kind=line.strip()
    if '<Report Command>:' in line:kind=line.strip()
    if re.match(r'^\s*\d+\s+[-+]?\d+\.\d+\s+',line) and 'OSER10' in line and '/RESET' in line:
        print(kind)
        print(line.strip())
print("\n=== OSER10 detailed recovery/removal path summaries ===")
for block in re.split(r'(?=Path Summary:)',summary):
    if not block.startswith('Path Summary:'):continue
    head=block.split('Data Arrival Path:',1)[0]
    if 'OSER10' in head and 'ff_dvi_reset_pipe' in head:
        print(head.strip())
print("\nRaw budget.tr retained. No pass/fail inference from missing arcs.")

print("\n=== physical window diagnostic (not signoff) ===")
# Standard removal table checks the preceding falling edge. To test
# release after the immediately following falling edge, subtract one
# full FCLK period. Recovery check is the next rising edge as reported.
period=1000/213.75
records={}
kind=''
for line in summary.splitlines():
    if '<Report Command>:' in line:
        kind='rec' if '-recovery' in line else 'rem' if '-removal' in line else ''
    m=re.match(r'^\s*\d+\s+(-?\d+\.\d+)\s+(\S+)\s+(\S*OSER10_\w+/RESET)\s+(dvi_(?:reset|serial)_clk:\[R\])\s+(dvi_serial_clk:\[([RF])\])\s+(-?\d+\.\d+)\s+',line)
    if m and kind:
        slack,src,dst,clk_from,clk_to,edge,relation=m.groups()
        records[(dst,kind,edge)]=(float(slack),float(relation))
for dst in sorted({key[0] for key in records}):
    if (dst,'rem','F') not in records or (dst,'rec','R') not in records:
        print(dst,'INCOMPLETE required arcs');continue
    rem,rel=records[(dst,'rem','F')]
    rec,rel_next=records[(dst,'rec','R')]
    if not (-period<rel<0 and 0<rel_next<=period):
        print(dst,'UNEXPECTED edge relation',rel,rel_next);continue
    after=rem-period
    print(f"{dst}: post-falling removal margin={after:+.3f} ns; next-rising recovery margin={rec:+.3f} ns")
print("Report only. Physical jitter/PLL phase tolerance, all latch domains and other timing checks still require review.")
