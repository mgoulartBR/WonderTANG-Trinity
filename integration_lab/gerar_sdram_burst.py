from pathlib import Path
p=Path('rtl/board_shell/sdram/ip_sdram_tangnano20k_c.v')
s=p.read_text(encoding='latin-1')
def rep(a,b):
 global s
 assert s.count(a)==1,(a,s.count(a))
 s=s.replace(a,b)
rep('module ip_sdram #(','module trinity_sdram_burst #(')
rep('output\t\t\t\tsdram_init_busy,','''output                sdram_init_busy,
    output wire           req_ready,
    output reg            done,
    input wire            burst2,
    input wire [31:0]     bus_wdata1,
    input wire [3:0]      bus_wdata_mask1,
    output reg [31:0]     bus_rdata1,''')
rep('reg\t\t[ 3:0]\t\t\t\tff_wdata_mask;', '''reg [3:0] ff_wdata_mask;
    reg ff_burst2;
    reg [31:0] ff_wdata1;
    reg [3:0] ff_wdata_mask1;
    reg ff_done_pending, ff_capture_second;
    assign req_ready = ff_sdr_ready && ff_main_state == c_main_state_ready;''')
rep("ff_wdata_mask\t<= 4'd0;",'''ff_wdata_mask <= 4'd0;
            ff_burst2 <= 0; ff_wdata1 <= 0; ff_wdata_mask1 <= 4'hF;''')
rep('ff_wdata_mask\t<= bus_wdata_mask;', '''ff_wdata_mask <= bus_wdata_mask;
            ff_burst2 <= burst2; ff_wdata1 <= bus_wdata1; ff_wdata_mask1 <= bus_wdata_mask1;''')
# BURST_LENGTH=2 and programmed burst writes (second beat masked for legacy).
rep("1'b1,\t\t\t\t\t\t//\tWrite burst mode", "1'b0,\t\t\t\t\t\t//\tWrite burst mode")
rep("3'b000\t\t\t\t\t\t//\tBurst length", "3'b001\t\t\t\t\t\t//\tBurst length")
# DQM on the second beat. Keep all original command timings.
anchor='''\t\t\t\t\tdefault:
\t\t\t\t\t\tbegin
\t\t\t\t\t\t\tff_sdr_command\t\t<= c_sdr_command_no_operation;'''
rep(anchor,'''                    c_main_state_nop3:
                        begin
                            ff_sdr_command <= c_sdr_command_no_operation;
                            ff_sdr_dq_mask <= !ff_burst2 ? 4'hF :
                                              ff_write ? ff_wdata_mask1 : 4'h0;
                        end
'''+anchor)
rep('''else if( ff_main_state == c_main_state_read_or_write ) begin
\t\t\tff_sdr_write_data <= ff_wdata;
\t\tend''','''else if( ff_main_state == c_main_state_read_or_write && ff_write && !ff_do_refresh ) begin
        ff_sdr_write_data <= ff_wdata;
    end
    else if( ff_main_state == c_main_state_nop3 && ff_write && ff_burst2 ) begin
        ff_sdr_write_data <= ff_wdata1;
    end''')
# Original beat 0 and rdata_en remain unchanged. Beat 1 captured on next
# half-cycle; done asserted on following clk, after beat 1 stable.
rep('''\tassign O_sdram_clk''','''    always @(posedge clk) begin
        if(!reset_n) begin
            ff_done_pending<=0; ff_capture_second<=0; done<=0;
        end else begin
            done<=ff_done_pending;
            ff_done_pending<=ff_main_state==c_main_state_finish ||
                             ff_main_state==c_main_state_finish2;
            ff_capture_second<=ff_main_state==c_main_state_finish &&
                               ff_burst2 && !ff_write && !ff_do_refresh;
        end
    end
    always @(posedge clk_sdram) begin
        if(!reset_n) bus_rdata1<=0;
        else if(ff_capture_second) bus_rdata1<=IO_sdram_dq;
    end

\tassign O_sdram_clk''')
Path('integration_lab/trinity_sdram_burst.v').write_text(s)
