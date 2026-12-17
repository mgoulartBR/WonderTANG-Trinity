// Synchronous test driver: alternating CPU/command, writes/reads, eviction,
// flush, and verification of all external memory words.
module cache_tb #(parameter CACHE_BITS=2)(input clk, input reset, output test_done, output test_fail);
  wire ready_cpu, ready_cmd, r_cpu, r_cmd, flush_end;
  wire [7:0] rd_cpu, rd_cmd;
  wire [17:0] mem_addr;
  wire mem_valid, mem_write;
  wire [31:0] mem_wdata;
  wire [3:0] mem_mask;
  reg mem_ren;
  reg [31:0] mem_rdata;
  reg [31:0] mem[0:7];
  reg [2:0] state;
  reg [5:0] idx;
  reg [15:0] cycles;
  reg fail, done;
  wire cpu_select = idx[0];
  wire request = state==1 || state==2;
  wire write_req = state==1;
  wire [7:0] value = (8'hA5 ^ {2'b0,idx});
  wire [17:0] addr = {12'b0,idx};
  integer i,j;
  vdp_command_cache #(.CACHE_BITS(CACHE_BITS)) u(
    .reset_n(!reset),.clk(clk),.start(1'b0),
    .cache_vram_address(addr),.cache_vram_valid(request && !cpu_select),
    .cache_vram_ready(ready_cmd),.cache_vram_write(write_req),.cache_vram_wdata(value),
    .cache_vram_rdata(rd_cmd),.cache_vram_rdata_en(r_cmd),
    .cache_flush_start(state==4),.cache_flush_end(flush_end),
    .cpu_vram_address(addr),.cpu_vram_valid(request && cpu_select),
    .cpu_vram_ready(ready_cpu),.cpu_vram_write(write_req),.cpu_vram_wdata(value),
    .cpu_vram_rdata(rd_cpu),.cpu_vram_rdata_en(r_cpu),
    .command_vram_address(mem_addr),.command_vram_valid(mem_valid),
    .command_vram_ready(1'b1),.command_vram_write(mem_write),
    .command_vram_wdata(mem_wdata),.command_vram_wdata_mask(mem_mask),
    .command_vram_rdata(mem_rdata),.command_vram_rdata_en(mem_ren));
  always @(posedge clk) begin
    if(reset) begin
      for(i=0;i<8;i=i+1) mem[i]<=0;
      mem_ren<=0; mem_rdata<=0;
      state<=1; idx<=0; cycles<=0; fail<=0; done<=0;
    end else begin
      cycles<=cycles+1;
      mem_ren<=mem_valid && !mem_write;
      if(mem_valid) begin
        if(mem_write) begin
          for(j=0;j<4;j=j+1)
            if(!mem_mask[j]) mem[mem_addr[4:2]][j*8+:8]<=mem_wdata[j*8+:8];
        end else mem_rdata<=mem[mem_addr[4:2]];
      end
      case(state)
        1: if(cpu_select ? ready_cpu : ready_cmd) begin
             if(idx==31) begin idx<=0;state<=2;end
             else idx<=idx+1;
           end
        2: if(cpu_select ? ready_cpu : ready_cmd) state<=3;
        3: if(r_cpu || r_cmd) begin
             if((cpu_select ? rd_cpu:rd_cmd)!=value || (cpu_select ? !r_cpu:!r_cmd)) fail<=1;
             if(idx==31) begin idx<=0; state<=4;end
             else begin idx<=idx+1;state<=2;end
           end
        4: state<=5;
        5: if(flush_end) begin
             for(i=0;i<8;i=i+1)
               for(j=0;j<4;j=j+1)
                 if(mem[i][j*8+:8] != (8'hA5 ^ (i*4+j))) fail<=1;
             done<=1;state<=6;
           end
      endcase
      if(cycles==1500 && !done) fail<=1;
    end
  end
  assign test_done = done;
  assign test_fail = fail;
endmodule
