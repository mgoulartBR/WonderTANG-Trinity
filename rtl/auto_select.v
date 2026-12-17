// Experimental: bus address decode and video ownership policy only.
// Already-accepted events, synchronized into clk by the future integration.
// No raw MSX bus synchronization, memory arbitration or HDMI clock switching.
module auto_select (
    input wire clk, reset_n,
    input wire io_cycle,
    input wire [7:0] port_addr,
    input wire claim68, claim90,
    output wire hit68, hitgeo, hit90,
    output reg select90,
    output reg selected_valid
);
    // 88-8C V9968, 8D/8F Geo3D. Never claim 8E (MegaRAM).
    assign hit68 = io_cycle && (port_addr >= 8'h88 && port_addr <= 8'h8C);
    assign hitgeo = io_cycle && (port_addr == 8'h8D || port_addr == 8'h8F);
    assign hit90 = io_cycle && port_addr[7:4] == 4'h6;
    // Each core accepts its own accesses regardless of video ownership.
    // Only a committed display-enable register write claims video.
    // If two synchronized claims collide, preserve the prior selection.
    always @(posedge clk) begin
        if (!reset_n) begin
            select90 <= 0;
            selected_valid <= 0;
        end else if (claim68 ^ claim90) begin
            selected_valid <= 1;
            select90 <= claim90;
        end
    end
endmodule
