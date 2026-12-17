`timescale 1ns/1ps
module integration_tb;
reg clk=0;
always #5 clk=~clk;
reg reset_n=0, dot=0, disable_sp=0, fetch_start=0,out_start=0;
reg [1:0] dspm=0;
reg [3:0] sgba=0,csp=0;
reg [8:0] vcnt=0;
reg req=0,ack=0;
reg [31:0] dout=0;
wire [18:0] addr;
wire [5:0] pa;
wire [1:0] pri;
wire eor;
sprite_upstream_sim gold(
 .RESET_n(reset_n),.CLK(clk),.DCLK_EN(dot),.DISABLE(disable_sp),
 .reg_dspm(dspm),.reg_sgba(sgba),.reg_csp(csp),
 .FETCH_START(fetch_start),.OUT_START(out_start),.VCNT(vcnt),
 .mem_req(req),.mem_ack(ack),.mem_dout(dout),.mem_addr(addr),
 .PA(pa),.PRI(pri),.EOR(eor)
);
// The production T9990_SPRITE instance is now the DUT, with its OWN FSM.
wire [18:0] dut_addr;
wire [5:0] dut_pa;
wire [1:0] dut_pri;
wire dut_eor;
sprite_integrated_sim dut(
 .RESET_n(reset_n),.CLK(clk),.DCLK_EN(dot),.DISABLE(disable_sp),
 .reg_dspm(dspm),.reg_sgba(sgba),.reg_csp(csp),
 .FETCH_START(fetch_start),.OUT_START(out_start),.VCNT(vcnt),
 .mem_req(req),.mem_ack(ack),.mem_dout(dout),.mem_addr(dut_addr),
 .PA(dut_pa),.PRI(dut_pri),.EOR(dut_eor)
);
`ifdef PAR_TEST
wire ld=reset_n && !disable_sp && !dut.copy_count[4];
wire launch=reset_n && !disable_sp && dot && (dut.spr_out_flag || dut.cur_out_flag);
wire [3:0] lane=dut.copy_count[3:0];
wire ready=1'b1;
wire conflict=1'b0;
`else
wire ld=dut.dual_load;
wire launch=dut.dual_launch;
wire [3:0] lane=dut.dual_lane;
wire ready=dut.dual_ready;
wire conflict=dut.dual_conflict;
`endif
wire [8:0] pixel={dut_eor,dut_pri,dut_pa};

integer period=5,cycle=0,waiting=0,latency=2,seed_case=0;
integer checks=0, mismatches=0, unknowns=0, overlaps=0, active_dots=0;
integer nonblank[0:2];
integer fetch_diff=0;
integer pre_copy_mismatch=0, spacing_violations=0, dot_violations=0;
integer case_overflows=0, cases=0, copies=0, completed_fetches=0;
integer last_copy[0:15];
integer last_dot=-1000;
reg prev_copy=0, prev_launch_precopy=0, prev_launch_active=0;
integer z;
always @(posedge clk) begin
 if(!reset_n) begin
    for(z=0;z<16;z=z+1) last_copy[z]=-1000;
    last_dot=-1000;prev_copy=0;prev_launch_precopy=0;prev_launch_active=0;
 end else begin
    if((addr!==dut_addr)||(gold.state!==dut.state)||
       (gold.fetch_index!==dut.fetch_index)||(gold.copy_count!==dut.copy_count))
          fetch_diff=fetch_diff+1;
    if(dot) begin
       // Actual consumer reads old sprite PA/PRI/EOR at this edge.
       if((^{eor,pri,pa})===1'bx) unknowns=unknowns+1;
       else begin
         checks=checks+1;
         if(pri!=2'b01) nonblank[dspm]=nonblank[dspm]+1;
         if(pixel!=={eor,pri,pa}) begin
           mismatches=mismatches+1;
           if(prev_launch_precopy) pre_copy_mismatch=pre_copy_mismatch+1;
           if(mismatches<=40)
             $display("MISMATCH case=%0d mode=%0d gap=%0d cycle=%0d old=%h new=%h pre_copy=%b last_launch=%b copy=%0d",seed_case,dspm,period,cycle,{eor,pri,pa},pixel,prev_launch_precopy,prev_launch_active,gold.copy_count);
         end
       end
       prev_launch_precopy=launch && prev_copy;
       prev_launch_active=launch;
    end
    if(ld) begin
       copies=copies+1;
       if(!ready||launch) overlaps=overlaps+1;
       if(cycle-last_copy[lane]<16) spacing_violations=spacing_violations+1;
       last_copy[lane]=cycle;
    end
    if(launch) begin
       active_dots=active_dots+1;
       if(cycle-last_dot<4||!ready) dot_violations=dot_violations+1;
       last_dot=cycle;
    end
    prev_copy=ld;
 end
end

// Synthetic VRAM service: state selects the class of response, current
// index/address selects content. REQ, ADDR and ACK are separate edges.
// Data remains stable during the extra fetch_attr cycle.
function automatic [31:0] response(input [3:0] st,input [6:0] idx,input [18:0] address);
 reg [31:0] r;
 reg [9:0] x;
 begin
    r=0;
    x=(idx%5==0) ? 10'd1021 : (idx%4);
    case(st)
       1: begin r[7:0]=(idx<(seed_case%3==0 ? 4 : 16)) ? vcnt[7:0]-(idx%4) : 8'd128;
                r[15:8]=idx; r[25:16]=x; r[29:28]=(idx%2==0 ? 2'b00 : 2'b10);
                r[31:30]=idx[1:0]; end
       3: r=32'h1234f678 ^ {13'd0,address};
       4: r=32'h9abcde01 ^ {13'd0,address};
       5: begin r[7:0]=vcnt[7:0]-3; r[16]=0; end
       6: begin r[7:0]=idx[0]?8'd4:8'd0; r[17:16]=0; r[23:22]=idx[0]?2'b01:2'b00; r[21]=1; end
       8: r=32'hf0aaa55a ^ {13'd0,address};
    endcase
    response=r;
 end
endfunction
task automatic tick(input fs,input os,input ds);
 begin
    @(negedge clk);
    fetch_start=fs;out_start=os;disable_sp=ds;
    dot=(cycle%period)==0;
    req=0;ack=0;
    if(!reset_n||fs||ds) waiting=0;
    else if(waiting!=0) begin
       waiting=waiting-1;
       if(waiting==0) begin ack=1;dout=response(gold.state,gold.fetch_index,addr);end
    end else if(!gold.fetch_attr && (gold.state==1||gold.state==3||gold.state==4||gold.state==5||gold.state==6||gold.state==8)) begin
       req=1;waiting=latency;
    end
    @(posedge clk); #1;
    cycle=cycle+1;
 end
endtask
task automatic run_case(input integer m,input integer gap,input integer copy_offset,input integer waitlat);
 integer i;
 reg seen_init,started,os;
 integer before_count,before_mismatch,before_unk,before_overlaps,before_dots;
 begin
    seed_case=seed_case+1;cases=cases+1;
    reset_n=0;period=gap;cycle=0;latency=waitlat;dspm=m[1:0];csp=seed_case[3:0];vcnt=(seed_case%4)*4+4;
    repeat(4) tick(0,0,0);
    // Reset the test counters' cycle origin before beginning the fetch.
    reset_n=1;
    before_count=checks;before_mismatch=mismatches;before_unk=unknowns;before_overlaps=overlaps;before_dots=active_dots;
    tick(1,0,0);
    seen_init=0;started=0;i=0;
    while(i<3500 && !started) begin
       if(gold.state==9) seen_init=1;
       os=seen_init && gold.copy_count==copy_offset && gold.state!=9;
       tick(0,os,0);
       if(os) started=1;
       i=i+1;
    end
    if(!started) begin $display("FETCH TIMEOUT case=%0d state=%0d copy=%0d",seed_case,gold.state,gold.copy_count);end
    else completed_fetches=completed_fetches+1;
    // 128 visible dot events, then a short disable/resume sequence.
    for(i=0;i<128*period;i=i+1) tick(0,0,0);
    repeat(2*period) tick(0,0,1);
    repeat(8*period) tick(0,0,0);
    if(conflict) case_overflows=case_overflows+1;
    $display("CASE %0d mode=%0d gap=%0d offset=%0d checks=%0d mismatches=%0d unknowns=%0d overlap=%0d active=%0d conflict=%b",seed_case,m,gap,copy_offset,checks-before_count,mismatches-before_mismatch,unknowns-before_unk,overlaps-before_overlaps,active_dots-before_dots,conflict);
 end
endtask
integer m,g,o;
initial begin
 for(m=0;m<3;m=m+1) nonblank[m]=0;
 for(m=0;m<3;m=m+1)
   for(g=0;g<4;g=g+1)
     for(o=0;o<4;o=o+1)
       run_case(m,g==0?4:g==1?5:g==2?7:20,o==0?0:o==1?3:o==2?9:16,2+(o%3));
 $display("SUMMARY cases=%0d fetch_complete=%0d checks=%0d mismatch=%0d pre_copy_mismatch=%0d unknowns=%0d active_dots=%0d copies=%0d overlap=%0d copy_spacing_violation=%0d dot_violation=%0d conflict_cases=%0d",cases,completed_fetches,checks,mismatches,pre_copy_mismatch,unknowns,active_dots,copies,overlaps,spacing_violations,dot_violations,case_overflows);
 $display("COVERAGE nonblank_P1=%0d nonblank_P2=%0d nonblank_bitmap=%0d fetch_diff=%0d",nonblank[0],nonblank[1],nonblank[2],fetch_diff);
 if(completed_fetches!=cases||active_dots<1000||copies<100||overlaps==0 || nonblank[0]==0 || nonblank[1]==0 || nonblank[2]==0)
    $display("INCONCLUSIVE: insufficient test coverage.");
 else if(mismatches||unknowns||spacing_violations||dot_violations||case_overflows||fetch_diff)
    $display("NOT EQUIVALENT in this diagnostic; do not integrate.");
 else $display("PASS in tested synthetic VRAM scenarios only; full VDP testing remains.");
 $finish;
end
endmodule
