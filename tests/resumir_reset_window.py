# v76 reset summary. Raw budget.tr is always kept; this is a reading aid.
from pathlib import Path
import re,sys
root=Path(sys.argv[1])
files=list(root.glob('**/budget.tr'))
if not files:
    print("NO_TIMING_REPORT: PnR did not generate budget.tr"); sys.exit(0)
s=files[0].read_text(errors='replace')
summary=s[s.index('Note:Core Timing Report'):] if 'Note:Core Timing Report' in s else s
for line in summary.splitlines():
    if any(x in line for x in ('<Setup Delay Model>','<Hold Delay Model>','<Numbers of Setup Violated Endpoints>','<Numbers of Hold Violated Endpoints>')):
        print(line.strip())
for line in summary.splitlines():
    if 'MHz' in line and re.search(r'^\s*\d+\s+clk(?:85m|42g)\s+\d',line):
        print(line.strip())

row=re.compile(r'^\s*\d+\s+(-?\d+\.\d+)\s+(\S+)\s+(\S+)\s+(\S+:\[[RF]\])\s+(\S+:\[[RF]\])\s')
def rows(pred):
    kind='';out={}
    for line in summary.splitlines():
        if '<Report Command>:' in line:
            kind='recovery' if '-recovery' in line else 'removal' if '-removal' in line else 'hold' if '-hold' in line else 'setup'
        m=row.match(line)
        if m and pred(m):
            slack,src,dst,lc,cc=m.groups()
            out[(kind,src,dst,lc,cc)]=float(slack)
    return out

print("\n=== v76 gated release: reset -> OSER10 RESET / CLKDIV RESETN ===")
print("Released by u_dvi_quiet while DHCEN holds FCLK/PCLK stopped. STA does not")
print("know the clock is stopped, so recovery/removal below are expected to appear;")
print("by construction no FCLK edge exists around the release (lab DVI_QUIET_RESET).")
gated=rows(lambda m:('OSER10' in m.group(3) and '/RESET' in m.group(3)) or 'u_div_tmds' in m.group(3))
for (k,src,dst,lc,cc),v in sorted(gated.items(),key=lambda x:x[1])[:16]:
    print(f"{k:8s} {v:+8.3f}  {src} -> {dst}  {lc} -> {cc}")
if not gated: print("NONE reported")
srcs={k[1] for k in gated}
bad=[x for x in srcs if 'dvi_quiet' not in x and 'dvi_rst' not in x]
print("LAUNCH:",", ".join(sorted(srcs)) or "-")
if bad: print("ATTENTION: reset launched from unexpected register(s):",bad)

print("\n=== v76 real requirement: CE -> DHCEN (setup/hold) ===")
ce=rows(lambda m:'dhcen' in m.group(3).lower() or 'stop_sync' in m.group(2))
for (k,src,dst,lc,cc),v in sorted(ce.items(),key=lambda x:x[1])[:12]:
    print(f"{k:8s} {v:+8.3f}  {src} -> {dst}  {lc} -> {cc}")
if not ce: print("NOT REPORTED as a timed path (check budget.tr / PnR log for DHCEN)")

print("\n=== clock propagation through DHCEN ===")
fc=rows(lambda m:'u_dvi' in m.group(3) and ('dvi_serial_clk' in m.group(5) or 'dvi_rgb_clk' in m.group(5)))
print(f"paths into u_dvi latched by dvi_serial_clk/dvi_rgb_clk: {len(fc)}")
neg=[(k,v) for k,v in fc.items() if v<0 and k[0] in ('setup','hold')]
print("negative setup/hold into u_dvi:",len(neg))
for (k,src,dst,lc,cc),v in sorted(neg,key=lambda x:x[1])[:8]:
    print(f"{k:8s} {v:+8.3f}  {src} -> {dst}  {lc} -> {cc}")
print("\nReport only, not signoff. Raw budget.tr retained.")
