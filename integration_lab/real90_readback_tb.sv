`timescale 1ns/1ps
// Real Tiny9990 timing generator, graphics, CPU port and VRAM scheduler.
// Actual burst controller and arbiter, with functional SDRAM command model.
module real90_readback_tb;
reg clk=0;always #5 clk=~clk;
reg reset_n=0;
wire mode90,sdram_init_busy;
wire core_reset_n=reset_n && mode90 && !sdram_init_busy;
reg csr_n=1,csw_n=1;
reg [3:0] mode=0;
reg [7:0] cd_in=0;
wire [7:0] cd_out;
wire wait_n,vmreq_n,dclk_en,hs,vs;
wire oe_n,we_n,rfsh_n,ack_n;
wire [18:0] addr;
wire [31:0] din,dout;
wire [2:0] size;
integer tick=0,period=8,latency=8;
wire ce21=(tick%4)==0;
wire ce14=(tick%6)==0;
wire mem_slot=(tick%period)==2;
always @(posedge clk) if(!core_reset_n)tick<=0;else tick<=tick+1;
T9990 core90(.RESET_n(core_reset_n),.CLK(clk),.CLK_21M_EN(ce21),.CLK_14M_EN(ce14),.CLK_25M_EN(1'b0),
 .CSR_n(csr_n),.CSW_n(csw_n),.MODE(mode),.CD_IN(cd_in),.CD_OUT(cd_out),.WAIT_n(wait_n),.VMREQ_n(vmreq_n),
 .RAM_REQ(mem_slot),.RAM_ACK_n(ack_n),.RAM_OE_n(oe_n),.RAM_WE_n(we_n),.RAM_RFSH_n(rfsh_n),
 .RAM_ADDR(addr),.RAM_DIN(din),.RAM_DIN_SIZE(size),.RAM_DOUT(dout),.DCLK_EN(dclk_en),.HS(hs),.VS(vs));
// The predecoded STOP strobe must match the old combinational decode
// on every edge, including back-to-back register writes and resets.
integer stop_seen=0;
always @(posedge clk) if(core90.rst_flag) begin
 if(core90.CMD_STOP_START !== (core90.CMD_START && core90.REG.OP==4'h0))
  $fatal(1,"STOP decode differs from R52 and CMD_START");
 if(core90.CMD_STOP_START)stop_seen=stop_seen+1;
end
wire req_valid,req_ready,req_write,req_refresh,req_burst2;
wire [20:0] req_word;
wire [31:0] req_data0,req_data1;
wire [3:0] req_mask0,req_mask1;
wire done;
wire [31:0] rdata0,rdata1;
vram90_refresh_adapter adapter(.reset_n(core_reset_n),.*);
wire backend_ready,backend_done,backend_rvalid,backend_valid,backend_refresh,backend_write,backend_burst2;
wire [20:0] backend_word;
wire [31:0] backend_data0,backend_data1,backend_rdata0,backend_rdata1;
wire [3:0] backend_mask0,backend_mask1;
trinity_memory_arbiter arb(
 .clk(clk),.reset_n(reset_n),.mode90_req(1'b1),.switch_safe(1'b1),.idle90(ack_n),.mode90(mode90),
 .legacy_missed(),.legacy_valid(1'b0),.legacy_refresh(1'b0),.legacy_write(1'b0),
 .legacy_word(16'd0),.legacy_data(32'd0),.legacy_mask(4'hf),.legacy_rvalid(),.legacy_rdata(),
 .req90_valid(req_valid),.req90_refresh(req_refresh),.req90_write(req_write),.req90_burst2(req_burst2),
 .req90_word(req_word),.req90_data0(req_data0),.req90_data1(req_data1),.req90_mask0(req_mask0),.req90_mask1(req_mask1),
 .req90_ready(req_ready),.done90(done),.rdata90_0(rdata0),.rdata90_1(rdata1),.*);
wire clk_sdram=~clk;
wire O_sdram_clk,O_sdram_cke,O_sdram_cs_n,O_sdram_ras_n,O_sdram_cas_n,O_sdram_wen_n;
wire [31:0] sim_dq_in,sim_dq_out;
wire sim_dq_oe;
wire [10:0] O_sdram_addr;
wire [1:0] O_sdram_ba;
wire [3:0] O_sdram_dqm;
trinity_sdram_burst_split #(.FREQ(85500000)) sdram(
 .req_ready(backend_ready),.done(backend_done),.burst2(backend_burst2),
 .bus_address(backend_word),.bus_valid(backend_valid),.bus_write(backend_write),.bus_refresh(backend_refresh),
 .bus_wdata(backend_data0),.bus_wdata1(backend_data1),.bus_wdata_mask(backend_mask0),.bus_wdata_mask1(backend_mask1),
 .bus_rdata(backend_rdata0),.bus_rdata1(backend_rdata1),.bus_rdata_en(backend_rvalid),.*);
reg [31:0] mem[0:262143];
reg [10:0] row_addr[0:3];
reg [31:0] model_dq=0;
reg drive=0;
assign sim_dq_in=drive?model_dq:32'd0;
wire [3:0] cmd={O_sdram_cs_n,O_sdram_ras_n,O_sdram_cas_n,O_sdram_wen_n};
integer waddr=0,rdaddr=0,rd_delay=0,write_second=0,read_second=0;
integer physical_modes=0,physical_reads=0,physical_writes=0,physical_refreshes=0;
integer l;
always @(posedge clk_sdram) if(!reset_n) begin
 physical_modes=0;physical_reads=0;physical_writes=0;physical_refreshes=0;rd_delay=0;write_second=0;
end else if(O_sdram_cke) begin
 if(write_second) begin
  for(l=0;l<4;l=l+1) if(!O_sdram_dqm[l]) begin
   if(!sim_dq_oe || ^sim_dq_out[l*8+:8]===1'bx)$fatal(1,"unknown second write");
   mem[waddr^1][l*8+:8]=sim_dq_out[l*8+:8];
  end
  write_second=0;
 end
 case(cmd)
  4'b0000: begin
   if(O_sdram_addr!==11'h021)$fatal(1,"wrong burst mode %h",O_sdram_addr);
   physical_modes=physical_modes+1;
  end
  4'b0001:physical_refreshes=physical_refreshes+1;
  4'b0011:row_addr[O_sdram_ba]=O_sdram_addr;
  4'b0100:begin
   waddr={O_sdram_ba,row_addr[O_sdram_ba],O_sdram_addr[7:0]};
   if(waddr>=262144||!O_sdram_addr[10])$fatal(1,"bad write addr");
   for(l=0;l<4;l=l+1)if(!O_sdram_dqm[l])begin
    if(!sim_dq_oe || ^sim_dq_out[l*8+:8]===1'bx)$fatal(1,"unknown first write");
    mem[waddr][l*8+:8]=sim_dq_out[l*8+:8];
   end
   write_second=1;physical_writes=physical_writes+1;
  end
  4'b0101:begin
   rdaddr={O_sdram_ba,row_addr[O_sdram_ba],O_sdram_addr[7:0]};
   if(rdaddr>=262144||!O_sdram_addr[10])$fatal(1,"bad read addr");
   rd_delay=2;physical_reads=physical_reads+1;
  end
 endcase
end
// Present data before the original controller's capture edge. This model
// validates sequence and lanes, not tAC, tOH, DQM read latency or board skew.
always @(negedge clk_sdram) begin
 if(!reset_n)begin drive=0;read_second=0;end
 else if(rd_delay>0)begin
  rd_delay=rd_delay-1;
  if(rd_delay==0)begin drive=1;model_dq=mem[rdaddr];read_second=1;end
 end else if(read_second)begin model_dq=mem[rdaddr^1];read_second=0;end
 else drive=0;
end

integer i;
reg [31:0] gold[0:262143];
integer reqs=0,done_count=0,rf=0,reads=0,writes=0,burst=0;
integer last_rf=-1,max_rf_gap=0;
reg pending=0,expected_read=0,expected_two=0;
reg [31:0] expected0,expected1;
always @(posedge clk) begin
 if(!core_reset_n)begin
  reqs=0;done_count=0;rf=0;reads=0;writes=0;burst=0;last_rf=-1;max_rf_gap=0;pending=0;
 end else begin
  if(done)begin
   if(!pending)$fatal(1,"completion without request");
   if(expected_read && (rdata0!==expected0 || (expected_two && rdata1!==expected1)))
    $fatal(1,"read mismatch got=%h/%h expected=%h/%h",rdata0,rdata1,expected0,expected1);
   pending=0;done_count=done_count+1;
  end
  if(req_valid&&req_ready)begin
   if(pending)$fatal(1,"overlapping requests");
   pending=1;reqs=reqs+1;
   expected_read=!req_refresh&&!req_write;expected_two=req_burst2;
   if(req_refresh)begin
    rf=rf+1;if(last_rf>=0&&tick-last_rf>max_rf_gap)max_rf_gap=tick-last_rf;last_rf=tick;
   end else begin
    if(req_word<21'h20000||req_word>21'h3ffff)$fatal(1,"VRAM address out of range");
    if(req_burst2)burst=burst+1;
    expected0=gold[req_word];expected1=gold[req_word^1];
    if(req_write)begin
     writes=writes+1;
     for(integer lane=0;lane<4;lane=lane+1)begin
      if(!req_mask0[lane])gold[req_word][lane*8+:8]=req_data0[lane*8+:8];
      if(req_burst2&&!req_mask1[lane])gold[req_word^1][lane*8+:8]=req_data1[lane*8+:8];
     end
    end else reads=reads+1;
   end
  end
 end
end
integer early_count=0;
always @(posedge clk) if(!core_reset_n)early_count<=0;else if(adapter.early_refresh)early_count<=early_count+1;
integer execs=0,busy_video=0,busy_refresh=0,busy_vc=0,busy_any=0,dots=0,video_slots=0,refresh_slots=0;
wire [2:0] slot_kind=core90.u_ram.timing_state;
always @(posedge clk)begin
 if(!core_reset_n)begin execs<=0;busy_any<=0;busy_video<=0;busy_refresh<=0;busy_vc<=0;dots<=0;video_slots<=0;refresh_slots<=0;end
 else begin
  if(dclk_en)dots<=dots+1;
  if(core90.MEM_TIMING.EXEC && slot_kind!=0)begin
   execs<=execs+1;
   if(slot_kind>=2&&slot_kind<=5)video_slots<=video_slots+1;
   if(slot_kind==6)refresh_slots<=refresh_slots+1;
   if(core90.u_ram.state!=0)begin
    busy_any<=busy_any+1;
    if(slot_kind==6)busy_refresh<=busy_refresh+1;
    else if(slot_kind==1)busy_vc<=busy_vc+1;
    else busy_video<=busy_video+1;
   end
  end
 end
end
task portwr(input [3:0] p,input [7:0] d);
 begin
  @(negedge clk);mode=p;cd_in=d;csw_n=0;
  @(negedge clk);csw_n=1;repeat(3)@(negedge clk);
 end
endtask
task regwr(input [5:0] r,input [7:0] d);
 begin portwr(4,{2'b10,r});portwr(3,d);end
endtask

integer failures=0;
task cpu_byte(input bit wr,input [7:0] data_in, output reg [7:0] data_out,output integer elapsed,output bit ok);
 begin
  @(negedge clk);mode=0;cd_in=data_in;csw_n=!wr;csr_n=wr;
  @(negedge clk);csw_n=1;csr_n=1;
  elapsed=1;ok=wait_n==0;
  while(ok&&!wait_n&&elapsed<250000)begin @(negedge clk);elapsed=elapsed+1;end
  ok=ok&&wait_n;data_out=cd_out;
  repeat(3)@(negedge clk);
 end
endtask
task cpu_roundtrip(input integer p,l,input [7:0] r6,input bit m14);
 integer n,written,readback,errors,elapsed,max_wait,total_wait;
 reg [7:0] out_data;
 reg ok;
 begin
  // Register 0..2 write address, 3..5 read address, auto increment.
  regwr(0,0);regwr(1,8'h20);regwr(2,0);
  written=0;readback=0;errors=0;max_wait=0;total_wait=0;ok=1;
  for(n=0;n<32&&ok;n=n+1)begin
   cpu_byte(1,n[7:0]^8'hA5,out_data,elapsed,ok);
   if(ok)written=written+1;
   if(elapsed>max_wait)max_wait=elapsed;
   total_wait=total_wait+elapsed;
  end
  if(ok)begin
   regwr(3,0);regwr(4,8'h20);regwr(5,0);
   for(n=0;n<32&&ok;n=n+1)begin
    cpu_byte(0,0,out_data,elapsed,ok);
    if(ok)begin readback=readback+1;if(out_data!==(n[7:0]^8'hA5))errors=errors+1;end
    if(elapsed>max_wait)max_wait=elapsed;
    total_wait=total_wait+elapsed;
   end
  end
  if(written!=32||readback!=32||errors!=0)failures=failures+1;
  $display("TRACE_CPU90_INTEGRATED period=%0d reference_latency=%0d r6=%h m14=%b written=%d read=%d errors=%d timeout=%b max_wait=%d total_wait=%d",
    p,l,r6,m14,written,readback,errors,!ok,max_wait,total_wait);
 end
endtask

integer tests_done=0, bytes_checked=0, pixel_errors=0;
reg [7:0] exp_row[0:5][0:63];
integer depth,stride;
reg [7:0] current_mode;
task portrd(input [3:0] p,output reg [7:0] d);
 begin
  @(negedge clk);mode=p;csr_n=0;
  @(negedge clk);d=cd_out;csr_n=1;
  repeat(3)@(negedge clk);
 end
endtask
task pair(input [5:0] regno,input integer value);
 begin regwr(regno,value[7:0]);regwr(regno+1,value[15:8]);end
endtask
task addr_cpu(input bit wr,input integer a);
 begin
  if(wr)begin pair(0,a);regwr(2,a[18:16]);end
  else begin pair(3,a);regwr(5,a[18:16]);end
 end
endtask
task write_row(input integer r);
 reg [7:0] rd;bit ok;integer elapsed;
 begin
  addr_cpu(1,(20+r)*stride);
  for(integer k=0;k<64;k=k+1)begin
   cpu_byte(1,exp_row[r][k],rd,elapsed,ok);
   if(!ok)$fatal(1,"P0 write timeout mode=%h row=%d byte=%d",current_mode,r,k);
  end
 end
endtask
task verify_rows(input integer stage);
 reg [7:0] rd;bit ok;integer elapsed,err0;
 begin
  err0=pixel_errors;
  for(integer r=0;r<6;r=r+1)begin
   addr_cpu(0,(20+r)*stride);
   for(integer k=0;k<64;k=k+1)begin
    cpu_byte(0,0,rd,elapsed,ok);
    if(!ok)$fatal(1,"P0 read timeout mode=%h stage=%d",current_mode,stage);
    bytes_checked=bytes_checked+1;
    if(rd!==exp_row[r][k]) begin
     if(pixel_errors-err0<8)$display("PIXEL_MISMATCH mode=%h stage=%0d row=%0d byte=%0d got=%h expected=%h",current_mode,stage,r,k,rd,exp_row[r][k]);
     pixel_errors=pixel_errors+1;
    end
   end
  end
  $display("TRACE_BLIT_CHECK mode=%h depth=%0d stage=%0d checked=384 errors=%0d",current_mode,depth,stage,pixel_errors-err0);
 end
endtask
function automatic integer getpixel(input integer r,x);
 integer b,shift;
 begin
  if(depth==16)getpixel={exp_row[r][2*x],exp_row[r][2*x+1]};
  else begin
   b=(x*depth)/8;shift=8-depth-(x*depth)%8;
   getpixel=(int'(exp_row[r][b])>>shift)&((1<<depth)-1);
  end
 end
endfunction
task setpixel(input integer r,x,v);
 integer b,shift,mask;
 begin
  if(depth==16)begin exp_row[r][2*x]=v[15:8];exp_row[r][2*x+1]=v[7:0];end
  else begin
   b=(x*depth)/8;shift=8-depth-(x*depth)%8;mask=((1<<depth)-1)<<shift;
   exp_row[r][b]=(int'(exp_row[r][b])&~mask)|((v<<shift)&mask);
  end
 end
endtask
task wait_status(input [7:0] mask,value);
 integer n;reg [7:0] st;
 begin
  n=0;portrd(5,st);
  while((st&mask)!=value&&n<250000)begin portrd(5,st);n=n+1;end
  if((st&mask)!=value)$fatal(1,"P5 timeout mode=%h op=%h mask=%h expected=%h status=%h",current_mode,core90.REG.OP,mask,value,st);
 end
endtask
task start_cmd(input [7:0] op,input integer sx,sy,dx,dy,nx,ny,input [7:0] arg,lo,input [15:0] color,wm);
 begin
  wait_status(8'h01,0);
  pair(32,sx);pair(34,sy);pair(36,dx);pair(38,dy);
  pair(40,nx);pair(42,ny);regwr(44,arg);regwr(45,lo);
  pair(46,wm);pair(48,color);regwr(52,op);
  wait_status(8'h01,8'h01);
 end
endtask
task finish_cmd(input [7:0] op,input integer t0);
 begin
  wait_status(8'h01,0);
  tests_done=tests_done+1;
  $display("TRACE_BLIT_CMD mode=%h depth=%0d opcode=%h clocks=%0d",current_mode,depth,op,tick-t0);
 end
endtask
integer p2_checked=0;
task check_p2(input [7:0] expected,mask,input integer tag);
 reg [7:0] rd;
 begin
  wait_status(8'h81,8'h81);portrd(2,rd);repeat(12)@(negedge clk);
  p2_checked=p2_checked+1;
  if((rd&mask)!==(expected&mask))begin
   pixel_errors=pixel_errors+1;
   $display("P2_MISMATCH mode=%h depth=%0d op=%h index=%0d got=%h expected=%h mask=%h",current_mode,depth,core90.REG.OP,tag,rd,expected,mask);
  end
 end
endtask
task readback_cases;
 integer t0,pix,ppb,sx,sy,dx,dy,nx,x,y,k,n,packed_byte;
 begin
  // POINT: test 4 adjacent x offsets (every byte lane for 8bpp),
  // select nonzero dummy DX to catch dependency on destination coordinates.
  for(integer off=0;off<4;off=off+1)begin
   pix=getpixel(1,16+off);
   t0=tick;start_cmd(8'hd0,16+off,21,9+off,55,1,1,0,8'h0c,0,16'hffff);
   if(depth==16)begin
    check_p2(pix[7:0],8'hff,off*2);check_p2(pix[15:8],8'hff,off*2+1);
   end else check_p2(8'(pix<<(8-depth)),8'(8'hff<<(8-depth)),off);
   finish_cmd(8'hd0,t0);
  end
  // LMCM: packed bytes, unaligned source, reverse scan order, two rows.
  // Width multiple of pixels/byte; don't assert unspecified padding bits.
  ppb=(depth>=8)?1:8/depth;
  nx=ppb*5;
  for(integer dir=0;dir<4;dir=dir+1)begin
   sx=(dir&1)?3+nx-1:3;
   sy=(dir&2)?22:21;
   t0=tick;start_cmd(8'h30,sx,sy,17,99,nx,2,8'(dir<<2),8'h0c,0,16'hffff);
   n=0;
   for(integer row=0;row<2;row=row+1)begin
    y=(dir&2)?sy-20-row:sy-20+row;
    for(integer b=0;b<5;b=b+1)begin
     if(depth==16)begin
      x=(dir&1)?sx-b:sx+b;
      pix=getpixel(y,x);
      check_p2(pix[7:0],8'hff,n);n=n+1;
      check_p2(pix[15:8],8'hff,n);n=n+1;
     end else begin
      packed_byte=0;
      for(integer j=0;j<ppb;j=j+1)begin
       k=b*ppb+j;
       x=(dir&1)?sx-k:sx+k;
       packed_byte=(packed_byte<<depth)|getpixel(y,x);
      end
      check_p2(packed_byte[7:0],8'hff,n);n=n+1;
     end
    end
   end
   finish_cmd(8'h30,t0);
  end
  $display("TRACE_P2_READBACK mode=%h depth=%0d cumulative_bytes=%0d cumulative_errors=%0d",current_mode,depth,p2_checked,pixel_errors);
 end
endtask
task blit_profile(input [7:0] r6,input integer bpp,rowbytes);
 integer t0,fill;
 reg [7:0] rd;
 begin
  @(negedge clk);reset_n=0;period=12;latency=8;
  repeat(8)@(negedge clk);reset_n=1;
  for(integer t=0;!core_reset_n&&t<100000;t=t+1)@(negedge clk);
  if(!core_reset_n)$fatal(1,"initialization/arbiter timeout");
  if(physical_modes!=1||physical_refreshes!=2)$fatal(1,"SDRAM initialization");
  repeat(32)@(negedge clk);
  current_mode=r6;depth=bpp;stride=rowbytes;
  portwr(7,0);regwr(6,r6);regwr(7,0);regwr(8,8'h80);
  $display("TRACE_BLIT_PROFILE mode=%h depth=%0d stride=%0d",r6,bpp,rowbytes);
  repeat(800000)@(negedge clk);
  // Seed two 3-row rectangles, using the real CPU port with WAIT.
  for(integer r=0;r<6;r=r+1)begin
   for(integer k=0;k<64;k=k+1)exp_row[r][k]=8'hB3^(r*29+k*7);
   write_row(r);
  end
  verify_rows(0);
  // LMMM: misaligned coordinates, nonuniform packed pixels, two separate areas.
  t0=tick;start_cmd(8'h40,3,20,11,23,13,3,0,8'h0c,0,16'hffff);
  finish_cmd(8'h40,t0);
  for(integer r=0;r<3;r=r+1)for(integer x=0;x<13;x=x+1)
   setpixel(r+3,11+x,getpixel(r,3+x));
  verify_rows(1);
  // LMMV: narrow nonaligned fill, full write mask; both neighboring pixels preserved.
  fill=16'haaaa&((1<<depth)-1);
  t0=tick;start_cmd(8'h20,0,0,5,20,9,3,0,8'h0c,16'haaaa,16'hffff);
  finish_cmd(8'h20,t0);
  for(integer r=0;r<3;r=r+1)for(integer x=5;x<14;x=x+1)setpixel(r,x,fill);
  verify_rows(2);
  // LMMV with XOR truth table, tests destination read-modify-write.
  t0=tick;start_cmd(8'h20,0,0,7,23,11,3,0,8'h06,16'haaaa,16'hffff);
  finish_cmd(8'h20,t0);
  for(integer r=3;r<6;r=r+1)for(integer x=7;x<18;x=x+1)setpixel(r,x,getpixel(r,x)^fill);
  verify_rows(3);
  if(bpp==8&&r6==8'h82)begin
   // PSET one pixel, POINT read back via P2.
   t0=tick;start_cmd(8'he0,0,0,19,21,1,1,0,8'h0c,16'h5a5a,16'hffff);
   finish_cmd(8'he0,t0);setpixel(1,19,8'h5a);verify_rows(4);
   t0=tick;start_cmd(8'hd0,19,21,0,0,1,1,0,8'h0c,0,16'hffff);
   wait_status(8'h81,8'h81);portrd(2,rd);
   if(rd!==8'h5a)begin pixel_errors=pixel_errors+1;$display("POINT_MISMATCH got=%h expected=5a",rd);end
   finish_cmd(8'hd0,t0);
   // LMMC 16 distinct bytes via P2; LMCM receives the same rectangle.
   t0=tick;start_cmd(8'h10,0,0,8,24,8,2,0,8'h0c,0,16'hffff);
   for(integer k=0;k<16;k=k+1)begin
    wait_status(8'h81,8'h81);portwr(2,8'hc0+k);repeat(12)@(negedge clk);
    setpixel(4+k/8,8+k%8,8'hc0+k);
   end
   finish_cmd(8'h10,t0);verify_rows(5);
   t0=tick;start_cmd(8'h30,8,24,0,0,8,2,0,8'h0c,0,16'hffff);
   for(integer k=0;k<16;k=k+1)begin
    wait_status(8'h81,8'h81);portrd(2,rd);repeat(12)@(negedge clk);
    if(rd!==(8'hc0+8'(k)))begin pixel_errors=pixel_errors+1;$display("LMCM_MISMATCH index=%0d got=%h",k,rd);end
   end
   finish_cmd(8'h30,t0);
   // Transparent source (zero) must leave destination unchanged.
   t0=tick;start_cmd(8'h20,0,0,4,20,13,3,0,8'h1c,0,16'hffff);
   finish_cmd(8'h20,t0);verify_rows(6);
  end
  readback_cases;
  // Start LMMC but withhold CPU data: STOP must abort pending transfer.
  wait_status(8'h01,0);regwr(52,8'h00);wait_status(8'h01,0);
  start_cmd(8'h10,0,0,8,24,8,2,0,8'h0c,0,16'hffff);
  wait_status(8'h81,8'h81);
  regwr(52,8'h0f); // low nibble is independent of opcode
  wait_status(8'h81,0);
  // No CPU data was supplied; none of the checked VRAM may change.
  verify_rows(7);
  $display("TRACE_BLIT_MEMORY mode=%h video_slots=%0d refresh_slots=%0d busy_video=%0d busy_refresh=%0d busy_vc=%0d req=%0d done=%0d writes=%0d physical_writes=%0d",
     r6,video_slots,refresh_slots,busy_video,busy_refresh,busy_vc,reqs,done_count,writes,physical_writes);
  if(busy_video!=0||busy_refresh!=0||video_slots==0||refresh_slots==0||writes==0)failures=failures+1;
  for(integer q=0;q<262144;q=q+1)if(mem[q]!==gold[q])$fatal(1,"physical memory mismatch %h mode=%h",q,r6);
 end
endtask
initial begin
 for(i=0;i<262144;i=i+1)begin mem[i]=32'h01020304^(i*32'h45d9f3b);gold[i]=mem[i];end
 blit_profile(8'h00,4,128); // P1
 blit_profile(8'h40,4,256); // P2
 blit_profile(8'h80,2,64);  // bitmap 2bpp, 256 wide
 blit_profile(8'h81,4,128);
 blit_profile(8'h82,8,256);
 blit_profile(8'h83,16,512);
 if(stop_seen!=12)$fatal(1,"expected 12 STOP strobes, got %0d",stop_seen);
 $display("PASS STOP_PREDECODE strobes=%0d",stop_seen);
 if(failures!=0||pixel_errors!=0)$fatal(1,"blit failures=%0d pixel_errors=%0d commands=%0d bytes_checked=%0d",failures,pixel_errors,tests_done,bytes_checked);
 $display("PASS REAL90_READBACK profiles=6 commands=%0d bytes_checked=%0d p2_checked=%0d pixel_errors=0 functional_model_only=1",tests_done,bytes_checked,p2_checked);
 $finish;
end
initial begin #1000000000;$fatal(1,"global timeout");end
endmodule
