`timescale 1ns/1ps
// Real Tiny9990 timing generator, graphics, CPU port and VRAM scheduler.
// Actual burst controller and arbiter, with functional SDRAM command model.
module geo_shared_memory_tb;
reg clk=0;always #5 clk=~clk;
reg reset_n=0;
wire mode90,sdram_init_busy;
reg mode90_req=0,switch_safe=0,run68=0,run90=0;
wire core_reset_n=reset_n && run90 && mode90 && !sdram_init_busy;
wire reset68_n=reset_n && run68 && !mode90 && !sdram_init_busy;
reg csr_n=1,csw_n=1;
reg [3:0] mode=0;
reg [7:0] cd_in=0;
wire [7:0] cd_out;
wire wait_n,vmreq_n,dclk_en,hs,vs;
wire oe_n,we_n,rfsh_n,ack_n;
wire [18:0] addr;
wire [31:0] din,dout;
wire [2:0] size;
integer tick=0,period=12,latency=8;
wire ce21=(tick%4)==0;
wire ce14=(tick%6)==0;
wire mem_slot=(tick%period)==2;
always @(posedge clk) if(!core_reset_n)tick<=0;else tick<=tick+1;
T9990 core90(.RESET_n(core_reset_n),.CLK(clk),.CLK_21M_EN(ce21),.CLK_14M_EN(ce14),.CLK_25M_EN(1'b0),
 .CSR_n(csr_n),.CSW_n(csw_n),.MODE(mode),.CD_IN(cd_in),.CD_OUT(cd_out),.WAIT_n(wait_n),.VMREQ_n(vmreq_n),
 .RAM_REQ(mem_slot),.RAM_ACK_n(ack_n),.RAM_OE_n(oe_n),.RAM_WE_n(we_n),.RAM_RFSH_n(rfsh_n),
 .RAM_ADDR(addr),.RAM_DIN(din),.RAM_DIN_SIZE(size),.RAM_DOUT(dout),.DCLK_EN(dclk_en),.HS(hs),.VS(vs));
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
wire legacy_missed,legacy_valid,legacy_refresh,legacy_write,legacy_rvalid;
wire raw_valid68,raw_refresh68;
wire [15:0] legacy_word;
wire [31:0] legacy_data,legacy_rdata;
wire [3:0] legacy_mask;
assign legacy_valid=reset68_n&&raw_valid68;
assign legacy_refresh=reset68_n&&raw_refresh68;
reg [2:0] cpu_addr68=0;
reg cpu_valid68=0,cpu_write68=1;
reg [7:0] cpu_data68=0;
wire cpu_ready68,cpu_rvalid68;
wire [7:0] cpu_rdata68;
wire vdp_ready68,vdp_rvalid68,geo_ready,geo_rvalid,geo_hit,geo_busy,geo_ce,geo_cmd_wr;
wire [7:0] vdp_rdata68,geo_rdata,geo_cmd_data;
wire [5:0] geo_cmd_num;
reg clk_eng=0;
always @(posedge clk)clk_eng<=~clk_eng;
geo3d_bus #(.MODEL_AW(10)) geo(
 .clk(clk),.clk_eng(clk_eng),.reset_n(reset68_n),
 .bus_address(cpu_addr68),.bus_ioreq(1'b1),.bus_write(cpu_write68),.bus_valid(cpu_valid68),
 .bus_wdata(cpu_data68),.hit(geo_hit),.bus_ready(geo_ready),.bus_rdata(geo_rdata),.bus_rdata_en(geo_rvalid),
 .cmd_wr(geo_cmd_wr),.cmd_num(geo_cmd_num),.cmd_data(geo_cmd_data),.cmd_ce(geo_ce),.run_busy(geo_busy));
assign cpu_ready68=geo_hit?geo_ready:vdp_ready68;
assign cpu_rvalid68=geo_rvalid|vdp_rvalid68;
assign cpu_rdata68=geo_rvalid?geo_rdata:vdp_rdata68;
vdp #(.CACHE_BITS(1)) core68(
 .reset_n(reset68_n),.clk(clk),.initial_busy(sdram_init_busy),
 .bus_address(cpu_addr68),.bus_ioreq(1'b1),.bus_write(cpu_write68),
 .bus_valid(cpu_valid68&&!geo_hit),.bus_wdata(cpu_data68),.bus_ready(vdp_ready68),
 .bus_rdata(vdp_rdata68),.bus_rdata_en(vdp_rvalid68),
 .vram_address(legacy_word),.vram_write(legacy_write),.vram_valid(raw_valid68),
 .vram_wdata(legacy_data),.vram_wdata_mask(legacy_mask),.vram_rdata(legacy_rdata),
 .vram_rdata_en(legacy_rvalid),.vram_refresh(raw_refresh68),
 .force_highspeed(1'b0),.button(2'b00),
 .ext_cmd_wr(geo_cmd_wr),.ext_cmd_num(geo_cmd_num),.ext_cmd_data(geo_cmd_data),.ext_cmd_ce(geo_ce));
trinity_memory_arbiter arb(
 .clk(clk),.reset_n(reset_n),.mode90_req(mode90_req),.switch_safe(switch_safe),.idle90(ack_n),.mode90(mode90),
 .legacy_missed(legacy_missed),.legacy_valid(legacy_valid),.legacy_refresh(legacy_refresh),.legacy_write(legacy_write),
 .legacy_word(legacy_word),.legacy_data(legacy_data),.legacy_mask(legacy_mask),.legacy_rvalid(legacy_rvalid),.legacy_rdata(legacy_rdata),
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


integer accepted68=0,reads68=0,writes68=0,refresh68=0,miss68=0;
integer switches=0,cpu_bytes68=0,cpu_bytes90=0,accepted_all=0,done_all=0;
integer completed90=0,submitted90=0;
reg pending68=0;
reg [31:0] expected68;
integer refresh_last=-1,refresh_gap=0,global_tick=0;
integer last68=-1,min68_gap=999999,near_refresh68=0,min_refresh_in=999999;
reg last68_rf=0,last68_wr=0;
reg [15:0] last68_addr=0;
reg [3:0] last68_phase=0;

always @(posedge clk) if(reset_n&&!sdram_init_busy)begin
 global_tick=global_tick+1;
 if(!reset68_n)last68=-1;
 if(backend_done)done_all=done_all+1;
 if(backend_ready&&(backend_valid||backend_refresh))begin
  accepted_all=accepted_all+1;
  if(backend_refresh)begin
   if(refresh_last>=0&&global_tick-refresh_last>refresh_gap)refresh_gap=global_tick-refresh_last;
   refresh_last=global_tick;
  end
 end
 if(done)completed90=completed90+1;
 if(req_valid&&req_ready)submitted90=submitted90+1;
 if(legacy_rvalid)begin
  if(mode90||!pending68||legacy_rdata!==expected68)
   $fatal(1,"legacy read routing/data mismatch mode=%b data=%h expected=%h",mode90,legacy_rdata,expected68);
  pending68=0;reads68=reads68+1;
 end
 if(legacy_valid||legacy_refresh)begin
  if(mode90||!backend_ready||legacy_valid&&legacy_refresh)begin
   miss68=miss68+1;
   $display("TRACE_LEGACY_MISS now=%0d phase=%0d h=%0d owner90=%b valid=%b refresh=%b write=%b addr=%h ready=%b state=%0d inflight=%b prev_tick=%0d gap=%0d prev_phase=%0d prev_rf=%b prev_wr=%b prev_addr=%h geo_run=%0d geo_busy=%b geo_ce=%b",
    global_tick,core68.w_screen_pos_x[3:0],core68.w_h_count,mode90,legacy_valid,legacy_refresh,legacy_write,legacy_word,backend_ready,sdram.ff_main_state,arb.inflight,last68,global_tick-last68,last68_phase,last68_rf,last68_wr,last68_addr,geo_runs,geo_busy,geo_ce);
   $fatal(1,"legacy slot missed");
  end
  if(last68>=0)begin
   if(global_tick-last68<min68_gap)min68_gap=global_tick-last68;
   if(legacy_refresh)begin
    if(global_tick-last68<min_refresh_in)min_refresh_in=global_tick-last68;
    if(global_tick-last68==8)near_refresh68=near_refresh68+1;
   end
  end
  if(legacy_refresh&&core68.w_screen_pos_x[3:0]!=2)
   $fatal(1,"refresh phase mismatch phase=%0d",core68.w_screen_pos_x[3:0]);
  last68=global_tick;last68_rf=legacy_refresh;last68_wr=legacy_write;
  last68_addr=legacy_word;last68_phase=core68.w_screen_pos_x[3:0];
  accepted68=accepted68+1;
  if(legacy_refresh)refresh68=refresh68+1;
  else if(legacy_write)begin
   writes68=writes68+1;
   for(integer lane=0;lane<4;lane=lane+1)
    if(!legacy_mask[lane])gold[legacy_word][lane*8+:8]=legacy_data[lane*8+:8];
  end else begin
   if(pending68)$fatal(1,"legacy overlapping read");
   pending68=1;expected68=gold[legacy_word];
  end
 end
 if(legacy_rvalid&&mode90||done&&!mode90)$fatal(1,"wrong owner completion");
 if(reset68_n&&core_reset_n)$fatal(1,"both engines enabled");
end
task wr68(input [2:0] p,input [7:0] d);
 integer timeout;
 begin
  @(negedge clk);cpu_addr68=p;#1;timeout=0;
  while(!cpu_ready68)begin @(negedge clk);timeout=timeout+1;if(timeout>100000)$fatal(1,"CPU68 write timeout");end
  cpu_addr68=p;cpu_data68=d;cpu_write68=1;cpu_valid68=1;
  @(negedge clk);cpu_valid68=0;
  repeat(8)@(negedge clk);
 end
endtask
task rd68(input [2:0] p,output reg [7:0] d);
 integer timeout;
 begin
  @(negedge clk);cpu_addr68=p;#1;timeout=0;
  while(!cpu_ready68)begin @(negedge clk);timeout=timeout+1;if(timeout>100000)$fatal(1,"CPU68 ready timeout");end
  cpu_addr68=p;cpu_write68=0;cpu_valid68=1;
  @(negedge clk);cpu_valid68=0;timeout=0;
  while(!cpu_rvalid68)begin @(negedge clk);timeout=timeout+1;if(timeout>100000)$fatal(1,"CPU68 read timeout");end
  d=cpu_rdata68;repeat(8)@(negedge clk);
 end
endtask
task reg68(input [5:0] r,input [7:0] d);
 begin wr68(1,d);wr68(1,8'h80|r);end
endtask
task screen68(input bit s8);
 begin
  reg68(0,s8?8'h0e:8'h06);reg68(1,8'h40);reg68(2,8'h1f);
  reg68(5,8'hef);reg68(6,8'h07);reg68(14,0);
  repeat(600000)@(negedge clk);
 end
endtask
task addr68(input bit wr,input integer a);
 begin reg68(14,8'(a>>14));wr68(1,a[7:0]);wr68(1,{1'b0,wr,a[13:8]});end
endtask
task stream68(input bit wr,input integer a,input [7:0] seed);
 reg [7:0] d;
 begin
  addr68(wr,a);
  for(integer j=0;j<64;j=j+1)begin
   if(wr)wr68(0,seed^8'(j));
   else begin
    rd68(0,d);if(d!==(seed^8'(j)))$fatal(1,"CPU68 data mismatch addr=%h index=%0d got=%h want=%h",a,j,d,seed^8'(j));
   end
   cpu_bytes68=cpu_bytes68+1;
  end
  while(!cpu_ready68)@(negedge clk);
  repeat(32)@(negedge clk);
 end
endtask

integer geo_runs=0,geo_pixels=0,geo_line=0,geo_lrmm=0;
always @(posedge clk) if(reset68_n&&geo_cmd_wr&&geo_cmd_num==46)begin
 if(geo_cmd_data[7:4]==7)geo_line=geo_line+1;
 else if(geo_cmd_data[7:4]==3)geo_lrmm=geo_lrmm+1;
end
task gwrite(input [7:0] idx,data);
 begin wr68(5,idx);wr68(7,data);end
endtask
task gword(input [7:0] idx,input integer value);
 begin gwrite(idx,value[7:0]);gwrite(idx+1,value[15:8]);end
endtask
task gread(input [7:0] idx,output reg [7:0] data);
 begin wr68(5,idx);rd68(7,data);end
endtask
task greadword(input [7:0] idx,output integer value);
 reg [7:0] a,b;
 begin gread(idx,a);gread(idx+1,b);value={b,a};end
endtask
task gstreamword(input integer v);
 begin wr68(7,v[7:0]);wr68(7,v[15:8]);end
endtask
task vertex(input integer x,y,z);
 begin gstreamword(x);gstreamword(y);gstreamword(z);end
endtask
task geo_vertices(input integer base);
 begin
  gwrite(8'h40,base[7:0]);gwrite(8'h68,base[9:8]);
  gword(8'h54,base);gwrite(8'h42,4);gwrite(8'h6a,0);
  wr68(5,8'h50);
  vertex(-8,8,64);vertex(8,8,64);vertex(8,-8,64);vertex(-8,-8,64);
 end
endtask
task paint_rect(input integer x0,y0,w,h,input [7:0] val);
 begin
  for(integer y=0;y<h;y=y+1)begin
   addr68(1,(y0+y)*256+x0);
   for(integer x=0;x<w;x=x+1)wr68(0,val);
  end
  while(!vdp_ready68)@(negedge clk);
  repeat(32)@(negedge clk);
 end
endtask
task check_pixel(input integer x,y,input [7:0] expected);
 reg [7:0] data;
 begin
  addr68(0,y*256+x);rd68(0,data);geo_pixels=geo_pixels+1;
  $display("TRACE_GEO_PIXEL run=%0d x=%0d y=%0d got=%h expected=%h",geo_runs,x,y,data,expected);
  if(data!==expected)$fatal(1,"GEO pixel mismatch x=%0d y=%0d got=%h want=%h run=%0d",x,y,data,expected,geo_runs);
 end
endtask
task geo_run(input [7:0] flags,input integer expected_draw);
 integer skip,draw,cull,t0,t,old_line,old_lrmm;
 reg [7:0] stat;
 begin
  old_line=geo_line;old_lrmm=geo_lrmm;t0=global_tick;
  gwrite(8'h48,flags);
  t=0;rd68(5,stat);
  while(!stat[0]&&t<1000)begin rd68(5,stat);t=t+1;end
  if(!stat[0])$fatal(1,"Geo RUN not asserted flags=%h",flags);
  t=0;
  while(stat[0]&&t<500000)begin rd68(5,stat);t=t+1;end
  if(stat[0])$fatal(1,"Geo busy timeout flags=%h",flags);
  for(t=0;geo_ce&&t<100000;t=t+1)@(negedge clk);
  if(geo_ce)$fatal(1,"Geo final CE timeout");
  repeat(64)@(negedge clk);
  greadword(8'h4a,skip);greadword(8'h4c,draw);greadword(8'h4e,cull);
  geo_runs=geo_runs+1;
  $display("TRACE_GEO flags=%h drawn=%0d skipped=%0d culled=%0d line=%0d lrmm=%0d clocks=%0d",flags,draw,skip,cull,geo_line-old_line,geo_lrmm-old_lrmm,global_tick-t0);
  if(draw!=expected_draw||skip!=0||cull!=0)$fatal(1,"Geo counters flags=%h",flags);
  if(flags[2])begin
   if(geo_lrmm==old_lrmm||geo_line!=old_line)$fatal(1,"expected LRMM only");
  end else if(geo_line==old_line||geo_lrmm!=old_lrmm)$fatal(1,"expected LINE only");
  if(flags==1&&geo_line-old_line!=4)$fatal(1,"expected four wireframe LINE commands");
 end
endtask
task geo_cases;
 reg [7:0] val;
 begin
  // Enable real V9968 extensions: unlock P4, R21 bit0=0.
  wr68(4,0);reg68(21,0);repeat(32)@(negedge clk);
  if(!core68.reg_ext_command_mode)$fatal(1,"V9968 extensions disabled");
  gread(8'h49,val);if(val!=8'h20)$fatal(1,"Geo ID got=%h",val);
  gread(8'h6f,val);if(val!=8'ha0)$fatal(1,"Geo AW got=%h",val);
  // Identity matrix; project square to x/y 40..56.
  for(integer k=0;k<9;k=k+1)gword(8'(k*2),(k==0||k==4||k==8)?16384:0);
  gword(8'h12,0);gword(8'h14,0);gword(8'h16,0);
  gword(8'h18,64);gword(8'h1a,48);gword(8'h1c,48);
  gword(8'h1e,16);gword(8'h20,256);gword(8'h22,212);
  gwrite(8'h44,8'he3);gwrite(8'h45,0);
  // Compatibility stream, legacy indices.
  geo_vertices(0);gwrite(8'h41,0);gwrite(8'h43,4);wr68(5,8'h51);
  for(integer k=0;k<4;k=k+1)begin wr68(7,8'(k));wr68(7,8'((k+1)%4));end
  paint_rect(38,38,21,21,0);
  geo_run(1,4);
  check_pixel(48,40,8'he3);check_pixel(40,48,8'he3);
  check_pixel(48,56,8'he3);check_pixel(56,48,8'he3);
  check_pixel(48,48,0);check_pixel(38,48,0);
  // Extended model indices 300..303 and face 300. Keep old model
  // untouched while exercising high-address entries.
  gwrite(8'h6f,1);gread(8'h6f,val);if(val!=8'ha1)$fatal(1,"Geo extended ID");
  geo_vertices(300);
  gword(8'h56,300);gwrite(8'h58,8'(300));gwrite(8'h6c,1);gwrite(8'h59,1);
  wr68(5,8'h52);for(integer k=0;k<4;k=k+1)wr68(7,8'(300+k));wr68(7,8'h55);
  gstreamword(0);gstreamword(0);gstreamword(-16384);wr68(7,8'h30);
  // Light opposite to normal -> base shade, then toward normal -> shade 6.
  gword(8'h5a,0);gword(8'h5c,0);gword(8'h5e,16384);
  paint_rect(38,38,21,21,0);geo_run(3,1);
  for(integer y=41;y<=55;y=y+7)for(integer x=41;x<=55;x=x+7)check_pixel(x,y,8'h30);
  check_pixel(38,48,0);check_pixel(58,48,0);
  gword(8'h5e,-16384);geo_run(3,1);
  check_pixel(48,48,8'h36);
  // Texture source is a constant color 17x17, disjoint from target.
  // Same high-address face, texture coordinates in matching high slot.
  paint_rect(80,100,17,17,8'h6d);
  gwrite(8'h58,8'(300));gwrite(8'h6c,1);wr68(5,8'h52);
  for(integer k=0;k<4;k=k+1)wr68(7,8'(300+k));wr68(7,8'h55);
  gstreamword(0);gstreamword(0);gstreamword(-16384);wr68(7,8'h80);
  gwrite(8'h65,8'(300));gwrite(8'h6e,1);wr68(5,8'h53);
  wr68(7,0);wr68(7,0);wr68(7,16);wr68(7,0);
  wr68(7,16);wr68(7,16);wr68(7,0);wr68(7,16);
  gword(8'h60,80);gword(8'h62,100);gwrite(8'h64,0);
  paint_rect(38,38,21,21,0);geo_run(7,1);
  for(integer y=41;y<=55;y=y+7)for(integer x=41;x<=55;x=x+7)check_pixel(x,y,8'h6d);
  check_pixel(38,48,0);check_pixel(58,48,0);check_pixel(88,108,8'h6d);
  // Retain textured result for re-read after several VDP alternations.
  $display("TRACE_GEO_COMPLETE runs=%0d samples=%0d line=%0d lrmm=%0d",geo_runs,geo_pixels,geo_line,geo_lrmm);
 end
endtask
task screen90;
 begin
  portwr(7,0);regwr(6,8'h83);regwr(7,0);regwr(8,8'h80);
  repeat(800000)@(negedge clk);
 end
endtask
task stream90(input bit wr,input integer a,input [7:0] seed);
 reg [7:0] d;bit ok;integer elapsed;
 begin
  if(wr)begin regwr(0,a[7:0]);regwr(1,a[15:8]);regwr(2,a[18:16]);end
  else begin regwr(3,a[7:0]);regwr(4,a[15:8]);regwr(5,a[18:16]);end
  for(integer j=0;j<64;j=j+1)begin
   cpu_byte(wr,seed^8'(j),d,elapsed,ok);
   if(!ok||(!wr&&d!==(seed^8'(j))))$fatal(1,"CPU90 data mismatch addr=%h index=%0d got=%h want=%h",a,j,d,seed^8'(j));
   cpu_bytes90=cpu_bytes90+1;
  end
 end
endtask
task quiesce_and_switch(input bit m);
 integer cycles;
 begin
  // Fresh-game switch only: no outstanding host access or command.
  // Stop the old core only at a completed SDRAM transaction boundary.
  @(negedge clk);cycles=0;
  while(!backend_ready||backend_done||arb.inflight||legacy_valid||legacy_refresh||
        req_valid||!ack_n||pending||pending68||(!mode90&&(geo_busy||geo_ce))||
        (mode90&&(core90.u_ram.state!=0||core90.STATUS.CE)))begin
   @(negedge clk);cycles=cycles+1;
   if(cycles>100000)$fatal(1,"quiescence timeout");
  end
  if(mode90)begin
   $display("TRACE_DUAL90 requests=%0d done=%0d reads=%0d writes=%0d refresh=%0d slots=%0d busy_video=%0d busy_refresh=%0d",
    reqs,done_count,reads,writes,rf,video_slots,busy_video,busy_refresh);
   if(reqs!=done_count||busy_video!=0||busy_refresh!=0||reads==0||rf==0)$fatal(1,"V9990 trace failure");
  end
  for(integer q=0;q<262144;q=q+1)if(mem[q]!==gold[q])$fatal(1,"physical memory mismatch %h",q);
  run68=0;run90=0;mode90_req=m;switch_safe=0;
  repeat(4)@(negedge clk);
  if(mode90===m)$fatal(1,"switch before safe gate");
  switch_safe=1;cycles=0;
  while(mode90!==m)begin @(negedge clk);cycles=cycles+1;if(cycles>32)$fatal(1,"arbiter switch timeout");end
  switches=switches+1;switch_safe=0;
  if(m)run90=1;else run68=1;
  repeat(32)@(negedge clk);
  $display("TRACE_DUAL_SWITCH n=%0d owner90=%b total68=%0d total90=%0d refresh_gap=%0d",switches,mode90,accepted68,submitted90,refresh_gap);
 end
endtask
initial begin
 for(i=0;i<262144;i=i+1)begin mem[i]=32'h31415927^(i*32'h45d9f3b);gold[i]=mem[i];end
 repeat(8)@(negedge clk);reset_n=1;
 for(integer t=0;!backend_ready&&t<100000;t=t+1)@(negedge clk);
 if(!backend_ready||physical_modes!=1||physical_refreshes!=2)$fatal(1,"SDRAM init");
 run68=1;repeat(32)@(negedge clk);
 screen68(0);stream68(1,16'h2000,8'h5a);stream68(0,16'h2000,8'h5a);
 for(integer r=0;r<3;r=r+1)begin
  quiesce_and_switch(1);
  screen90();
  if(r!=0)stream90(0,19'h02000,8'(8'ha5^(r-1)));
  stream90(1,19'h02000,8'(8'ha5^r));stream90(0,19'h02000,8'(8'ha5^r));
  quiesce_and_switch(0);
  screen68(0);stream68(0,16'h2000,8'h5a);
  screen68(1);stream68(1,16'h5000,8'(8'hc3^r));stream68(0,16'h5000,8'(8'hc3^r));
  if(r==0)geo_cases();
  else begin
   // The Screen 8 pattern lives on row 80, outside the Geo destination/source.
   check_pixel(48,48,8'h6d);check_pixel(88,108,8'h6d);
  end
  // Check first pattern again after a different legacy video mode.
  screen68(0);stream68(0,16'h2000,8'h5a);
 end
 // Final switch verifies last legacy session did not damage V9990 VRAM.
 quiesce_and_switch(1);screen90();stream90(0,19'h02000,8'ha7);
 quiesce_and_switch(0);screen68(1);stream68(0,16'h5000,8'hc1);
 // Exhaustively check the interior and source after all eight switches.
 for(integer y=41;y<=55;y=y+1)
  for(integer x=41;x<=55;x=x+1)check_pixel(x,y,8'h6d);
 for(integer y=100;y<=116;y=y+1)
  for(integer x=80;x<=96;x=x+1)check_pixel(x,y,8'h6d);
 for(integer y=40;y<=56;y=y+1)begin
  check_pixel(38,y,0);check_pixel(58,y,0);
 end
 $display("TRACE_GEO_PERSISTENCE complete samples=%0d",geo_pixels);
 // Wait for a safe edge before checking totals.
 @(negedge clk);
 while(!backend_ready||backend_done||arb.inflight||legacy_valid||legacy_refresh||pending68)@(negedge clk);
 run68=0;
 for(i=0;i<262144;i=i+1)if(mem[i]!==gold[i])$fatal(1,"final SDRAM mismatch %h",i);
 if(legacy_missed||miss68||accepted_all!=done_all||submitted90!=completed90||
    accepted68==0||refresh68==0||writes68==0||reads68==0||switches!=8||physical_modes!=1||geo_runs!=4||geo_pixels!=582||geo_line!=38||geo_lrmm!=17)
  $fatal(1,"dual accounting accepted=%d done=%d sticky=%b",accepted_all,done_all,legacy_missed);
 $display("TRACE_LEGACY_TIMING min_gap=%0d min_gap_before_refresh=%0d adjacent_slot_refresh=%0d",min68_gap,min_refresh_in,near_refresh68);
 $display("PASS GEO_SHARED_MEMORY switches=%0d legacy=%0d v9990=%0d reads68=%0d writes68=%0d refresh68=%0d cpu68=%0d cpu90=%0d accepted=%0d done=%0d max_refresh_gap=%0d geo_runs=%0d geo_samples=%0d",
   switches,accepted68,submitted90,reads68,writes68,refresh68,cpu_bytes68,cpu_bytes90,accepted_all,done_all,refresh_gap,geo_runs,geo_pixels);
 $finish;
end
initial begin #1000000000;$fatal(1,"global timeout");end
endmodule
