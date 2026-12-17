import pyslang as s
import xml.etree.ElementTree as ET
from pathlib import Path
import sys
status=0
for p in sorted(Path('projetos').glob('*/budget.gprj')):
    options=s.ast.CompilationOptions()
    options.flags |= s.ast.CompilationFlags.AllowUseBeforeDeclare
    options.flags |= s.ast.CompilationFlags.IgnoreUnknownModules # Gowin DPB primitive resolved by vendor tool
    options.topModules={'tangnano20k_vdp_cartridge' if p.parent.name.startswith(('CASCO','PNR')) else 'budget_probe'}
    bag=s.Bag();bag.compilationOptions=options
    comp=s.ast.Compilation(bag)
    for f in ET.parse(p).findall('.//File'):
        if f.attrib.get('type') not in ('file.verilog','file.systemverilog'): continue
        if '/dvi_tx/' in f.attrib['path']: continue # encrypted Gowin IP; needs vendor tool
        comp.addSyntaxTree(s.syntax.SyntaxTree.fromFile(str(p.parent/f.attrib['path'])))
    ds=comp.getAllDiagnostics()
    errors=[d for d in ds if d.isError()]
    print(p, 'errors:',len(errors),'diagnostics:',len(ds))
    print(s.DiagnosticEngine.reportAll(comp.sourceManager,ds))
    if errors:status=1
sys.exit(status)
