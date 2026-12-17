#!/usr/bin/env python3
"""Generate non-functional placement/routing probes. Never program these."""
from pathlib import Path
import xml.etree.ElementTree as ET
import json,re
ROOT=Path(__file__).resolve().parent
# Port widths (scalar = 1). Independent stimulus bits held in a shift bank.
in68=dict(initial_busy=1,bus_address=3,bus_ioreq=1,bus_write=1,bus_valid=1,bus_wdata=8,
          vram_rdata=32,vram_rdata_en=1,force_highspeed=1,button=2)
out68=dict(bus_ready=1,bus_rdata=8,bus_rdata_en=1,int_n=1,vram_address=16,vram_write=1,
    vram_valid=1,vram_wdata=32,vram_wdata_mask=4,vram_refresh=1,display_hs=1,display_vs=1,
    display_en=1,display_r=8,display_g=8,display_b=8,**{f'pulse{i}':1 for i in range(8)})
in90=dict(CLK_21M_EN=1,CLK_14M_EN=1,CLK_25M_EN=1,CSR_n=1,CSW_n=1,MODE=4,CD_IN=8,
          RAM_REQ=1,RAM_ACK_n=1,RAM_DOUT=32)
out90=dict(CD_OUT=8,WAIT_n=1,INT0_n=1,INT1_n=1,DREQ_n=1,VMREQ_n=1,RAM_OE_n=1,
    RAM_WE_n=1,RAM_RFSH_n=1,RAM_ADDR=19,RAM_DIN=32,RAM_DIN_SIZE=3,HS=1,VS=1,R=5,G=5,B=5,
    Ys=1,DCLK_EN=1,RESO=3,HSCN=1,IL=1,EO=1)
def decl(name,w): return f'wire [{w-1}:0] {name};' if w>1 else f'wire {name};'
def generate(name, h68,h90,aw=10,cache_bits=3):
    p=ROOT/'projetos'/name;p.mkdir(parents=True,exist_ok=True)
    s=['// Synthesis only. NOT FUNCTIONAL HARDWARE.', 'module budget_probe(input wire clk68, clkgeo, clk90, scan_clk, reset_n,',
       'input wire scan_in68, scan_in90, output wire [7:0] observe68, observe90);']
    files=[]
    for h,label,ii,oo in [(h68,'a',in68,out68),(h90,'b',in90,out90)]:
        num=68 if label=='a' else 90
        if not h:
            s += [f"assign observe{num}=8'b0;"];continue
        width=sum(ii.values()); s += [f'reg [{width-1}:0] scan{num};',
            f'always @(posedge scan_clk) scan{num} <= {{scan{num}[{width-2}:0],scan_in{num}}};']
        offset=0
        for k,w in ii.items():
            s += [decl(label+'_'+k,w),f'assign {label}_{k}=scan{num}[{offset} +: {w}];'];offset+=w
        for k,w in oo.items():s.append(decl(label+'_'+k,w))
        if h and num==68:
            s += ['wire geo_hit, geo_ready, geo_en, geo_busy, cmd_wr, cmd_ce;',
                  'wire [7:0] geo_data,cmd_data; wire [5:0] cmd_num;',
                  f'geo3d_bus #(.MODEL_AW({aw})) geo(.clk(clk68),.clk_eng(clkgeo),.reset_n(reset_n),',
                  '.bus_address(a_bus_address),.bus_ioreq(a_bus_ioreq),.bus_write(a_bus_write),',
                  '.bus_valid(a_bus_valid),.bus_wdata(a_bus_wdata),.hit(geo_hit),',
                  '.bus_ready(geo_ready),.bus_rdata(geo_data),.bus_rdata_en(geo_en),',
                  '.cmd_wr(cmd_wr),.cmd_num(cmd_num),.cmd_data(cmd_data),.cmd_ce(cmd_ce),.run_busy(geo_busy));']
            con={k:'a_'+k for k in list(ii)+list(oo)}
            con.update(reset_n='reset_n',clk='clk68',bus_valid='a_bus_valid & ~geo_hit',
                ext_cmd_wr='cmd_wr',ext_cmd_num='cmd_num',ext_cmd_data='cmd_data',ext_cmd_ce='cmd_ce')
            s += [f'vdp #(.CACHE_BITS({cache_bits})) v68('+',\n'.join(f'.{k}({v})' for k,v in con.items())+');']
            extras=['geo_hit','geo_ready','geo_en','geo_busy']+[f'geo_data[{i}]' for i in range(8)]
            files+=sorted((ROOT/'rtl/v9968').glob('*.v'))+sorted((ROOT/'rtl/geo3d').glob('*.v'))+sorted((ROOT/'rtl/ram').glob('*.v'))
        else:
            con={k:'b_'+k for k in list(ii)+list(oo)}
            con.update(RESET_n='reset_n',CLK='clk90')
            s += ['T9990 v90('+',\n'.join(f'.{k}({v})' for k,v in con.items())+');']
            extras=[]
            # Match original Gowin project file order.
            files+=sorted(f for f in (ROOT/'rtl/tiny9990').glob('*.sv')
                          if f.name != ('t9990_sprite.sv' if 'PAR' in name else 't9990_sprite_parallel_bram.sv'))
            if 'PAR' not in name: files+=sorted((ROOT/'rtl/tiny9990').glob('sprite_*.v'))
        bits=[f'{label}_{k}[{i}]' if w>1 else f'{label}_{k}' for k,w in oo.items() for i in range(w)]+extras
        for i in range(8):s += [f'assign observe{num}[{i}]='+' ^ '.join(bits[i::8])+';']
    s+=['endmodule']; (p/'budget_probe.sv').write_text('\n'.join(s)+'\n')
    project=ET.Element('Project');ET.SubElement(project,'Template').text='FPGA';ET.SubElement(project,'Version').text='5'
    ET.SubElement(project,'Device',name='GW2AR-18C',pn='GW2AR-LV18QN88C8/I7').text='gw2ar18c-000'
    fl=ET.SubElement(project,'FileList')
    for f in files:
        ET.SubElement(fl,'File',path='../../'+f.relative_to(ROOT).as_posix(),type='file.verilog',enable='1')
    ET.SubElement(fl,'File',path='budget_probe.sv',type='file.verilog',enable='1')
    ET.indent(project)
    (p/'budget.gprj').write_text('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE gowin-fpga-project>\n'+ET.tostring(project,encoding='unicode')+'\n')
    (p/'synth.tcl').write_text('open_project budget.gprj\nset_option -top_module budget_probe\nset_option -verilog_std sysv2017\nrun syn\n')
# Synthetic probes with the complete working board shell added to the
# V9990 core. No V9990 pinout, memory bus or physical wiring is implemented.
def shell(name,aw=10):
    generate(name,False,True)
    p=ROOT/'projetos'/name
    source=ROOT/'rtl/board_shell'
    top=(source/'board_original.v').read_text()
    top=top.replace('module tangnano20k_vdp_cartridge (','module tangnano20k_vdp_cartridge (\n    input wire probe_clk90, probe_scan, probe_reset_n,\n    output wire [7:0] probe_observe,',1)
    top=top.replace('vdp u_v9958 (','vdp #(.CACHE_BITS(1)) u_v9958 (',1)
    top=top.replace('geo3d_bus u_geo3d (',f'geo3d_bus #(.MODEL_AW({aw})) u_geo3d (',1)
    inst='''    // Independent synthesis observation only. NOT a physical integration.
    budget_probe u_probe90(.clk68(1'b0),.clkgeo(1'b0),.clk90(probe_clk90),
        .scan_clk(clk27m),.reset_n(probe_reset_n),.scan_in68(1'b0),.scan_in90(probe_scan),
        .observe68(),.observe90(probe_observe));
'''
    top=top[:top.rindex('endmodule')]+inst+top[top.rindex('endmodule'):]
    (p/'board_probe.v').write_text(top)
    project=ET.parse(p/'budget.gprj')
    fl=project.find('FileList')
    files=[source/'board/board_id.sv',source/'board/wt101c/board_wt101c_config.sv']
    for d in ['msx_slot','debugger','dvi_tx','sdram','ws2812_led']:
        files+=sorted((source/d).glob('*.v'))
    files+=sorted((ROOT/'rtl/ram').glob('*.v'))+sorted((ROOT/'rtl/geo3d').glob('*.v'))+sorted((ROOT/'rtl/v9968').glob('*.v'))
    for i,f in enumerate(files):
        fl.insert(i,ET.Element('File',path='../../'+f.relative_to(ROOT).as_posix(),type='file.verilog',enable='1'))
    ET.SubElement(fl,'File',path='board_probe.v',type='file.verilog',enable='1')
    ET.indent(project)
    (p/'budget.gprj').write_text('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE gowin-fpga-project>\n'+ET.tostring(project.getroot(),encoding='unicode')+'\n')
    (p/'synth.tcl').write_text('open_project budget.gprj\nset_option -top_module tangnano20k_vdp_cartridge\nset_option -verilog_std sysv2017\nrun syn\n')

# The probe has no physical I/O of its own in these builds. Stimulus is from
# an existing input sampled at the VDP clock, observations go to the red
# video byte through an XOR. This is artificial and NOT a video implementation.
def pnr_probe(name,aw,goal,fix_geo,place=1,route=1):
    shell(name,aw)
    p=ROOT/'projetos'/name
    top=(p/'board_probe.v').read_text()
    top=top.replace('    input wire probe_clk90, probe_scan, probe_reset_n,\n    output wire [7:0] probe_observe,\n','',1)
    top=top.replace('    // Independent synthesis observation only. NOT a physical integration.',
        """    // Placement-only artificial stimulus and observation; NEVER FLASH.
    reg probe_scan = 1'b0;
    always @(posedge clk85m) probe_scan <= buf_d[0];
    // No extra physical pins. Core uses existing clock solely to measure packing.
""",1)
    top=top.replace('.clk90(probe_clk90)','.clk90(clk85m)').replace('.scan_clk(clk27m),.reset_n(probe_reset_n)','.scan_clk(clk85m),.reset_n(reset_n)')
    top,n=re.subn(r'(\.I_rgb_r\s*\()\s*w_video_r\s*(\))',r'\1 w_video_r ^ probe_observe \2',top,count=1)
    assert n==1
    top=top.replace('wire\t\t\tdvi_serial_clk;', 'wire [7:0] probe_observe;\n\twire\t\t\tdvi_serial_clk;',1)
    assert 'wire [7:0] probe_observe;' in top
    # Ensure the original output is retained and every probe bit stays observable.
    assert 'w_video_r ^ probe_observe' in top
    assert 'probe_clk90' not in top and 'probe_reset_n' not in top
    (p/'board_probe.v').write_text(top)
    # Preserve physical I/O constraints. On auto layout omit instance placements
    # and groups (the synthesizer can rename optimized instances).
    source=ROOT/'rtl/board_shell'
    original=(source/'board_original.cst').read_text()
    if fix_geo:
        assert aw==10
        cst=original
    else:
        cst='\n'.join(l for l in original.splitlines() if re.match(r'\s*(IO_LOC|IO_PORT)\b',l))+'\n'
    (p/'probe.cst').write_text(cst)
    (p/'probe.sdc').write_text((source/'board_original.sdc').read_text())
    project=ET.parse(p/'budget.gprj')
    fl=project.find('FileList')
    ET.SubElement(fl,'File',path='probe.cst',type='file.cst',enable='1')
    ET.SubElement(fl,'File',path='probe.sdc',type='file.sdc',enable='1')
    ET.indent(project)
    (p/'budget.gprj').write_text('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE gowin-fpga-project>\n'+ET.tostring(project.getroot(),encoding='unicode')+'\n')
    # Same known working board config (but explicitly do not flash).
    cfg=json.loads((source/'board_original_process_config.json').read_text())
    cfg.update(OUTPUT_BASE_NAME='budget',Convert_SDP32_36_to_SDP16_18=False,Optimization_Goal=goal.capitalize(),Place_Option=str(place),Route_Option=str(route),TopModule='tangnano20k_vdp_cartridge',Verilog_Standard='Vlg_Std_Sysv2017')
    impl=p/'impl';impl.mkdir(exist_ok=True)
    (impl/'budget_process_config.json').write_text(json.dumps(cfg,indent=2)+'\n')
    (p/'synth.tcl').write_text(
        'open_project budget.gprj\n'
        'set_option -top_module tangnano20k_vdp_cartridge\n'
        'set_option -verilog_std sysv2017\n'
        'set_option -place_option '+str(place)+'\n'
        'set_option -route_option '+str(route)+'\n'
        'if {[catch {set_option -opt_goal '+goal+'} why]} {puts "AVISO opt_goal: $why"}\n'
        'if {[catch {set_option -convert_sdp32_36_to_sdp16_18 0} why]} {puts "AVISO convert_sdp: $why"}\n'
        'run all\n')
pnr_probe('PNR_DUAL_ATTR_AREA',10,'area',False)
pnr_probe('PNR_PAR_ATTR_AREA',10,'area',False)
