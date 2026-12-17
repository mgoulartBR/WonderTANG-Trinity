module auto_select_formal(
    input wire clk, reset_n, io_cycle,
    input wire [7:0] port_addr,
    input wire claim68, claim90
);
    wire hit68, hitgeo, hit90, select90, selected_valid;
    auto_select dut(clk,reset_n,io_cycle,port_addr,claim68,claim90,
                    hit68,hitgeo,hit90,select90,selected_valid);
    reg past_valid=0;
    always @* begin
        assert(hit68 == (io_cycle && (port_addr==8'h88 || port_addr==8'h89 ||
                 port_addr==8'h8a || port_addr==8'h8b || port_addr==8'h8c)));
        assert(hitgeo == (io_cycle && (port_addr==8'h8d || port_addr==8'h8f)));
        assert(hit90 == (io_cycle && port_addr>=8'h60 && port_addr<=8'h6f));
        assert(!(hit68 && hitgeo) && !(hit68 && hit90) && !(hitgeo && hit90));
        if (port_addr == 8'h8e) assert(!(hit68 || hitgeo || hit90));
    end
    always @(posedge clk) begin
        past_valid <= 1;
        if (past_valid) begin
            if (!$past(reset_n)) assert(!select90 && !selected_valid);
            else if ($past(claim68) && !$past(claim90)) assert(!select90 && selected_valid);
            else if (!$past(claim68) && $past(claim90)) assert(select90 && selected_valid);
            else assert(select90==$past(select90) && selected_valid==$past(selected_valid));
        end
    end
endmodule
