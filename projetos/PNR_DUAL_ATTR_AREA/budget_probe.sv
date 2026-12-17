// Synthesis only. NOT FUNCTIONAL HARDWARE.
module budget_probe(input wire clk68, clkgeo, clk90, scan_clk, reset_n,
input wire scan_in68, scan_in90, output wire [7:0] observe68, observe90);
assign observe68=8'b0;
reg [50:0] scan90;
always @(posedge scan_clk) scan90 <= {scan90[49:0],scan_in90};
wire b_CLK_21M_EN;
assign b_CLK_21M_EN=scan90[0 +: 1];
wire b_CLK_14M_EN;
assign b_CLK_14M_EN=scan90[1 +: 1];
wire b_CLK_25M_EN;
assign b_CLK_25M_EN=scan90[2 +: 1];
wire b_CSR_n;
assign b_CSR_n=scan90[3 +: 1];
wire b_CSW_n;
assign b_CSW_n=scan90[4 +: 1];
wire [3:0] b_MODE;
assign b_MODE=scan90[5 +: 4];
wire [7:0] b_CD_IN;
assign b_CD_IN=scan90[9 +: 8];
wire b_RAM_REQ;
assign b_RAM_REQ=scan90[17 +: 1];
wire b_RAM_ACK_n;
assign b_RAM_ACK_n=scan90[18 +: 1];
wire [31:0] b_RAM_DOUT;
assign b_RAM_DOUT=scan90[19 +: 32];
wire [7:0] b_CD_OUT;
wire b_WAIT_n;
wire b_INT0_n;
wire b_INT1_n;
wire b_DREQ_n;
wire b_VMREQ_n;
wire b_RAM_OE_n;
wire b_RAM_WE_n;
wire b_RAM_RFSH_n;
wire [18:0] b_RAM_ADDR;
wire [31:0] b_RAM_DIN;
wire [2:0] b_RAM_DIN_SIZE;
wire b_HS;
wire b_VS;
wire [4:0] b_R;
wire [4:0] b_G;
wire [4:0] b_B;
wire b_Ys;
wire b_DCLK_EN;
wire [2:0] b_RESO;
wire b_HSCN;
wire b_IL;
wire b_EO;
T9990 v90(.CLK_21M_EN(b_CLK_21M_EN),
.CLK_14M_EN(b_CLK_14M_EN),
.CLK_25M_EN(b_CLK_25M_EN),
.CSR_n(b_CSR_n),
.CSW_n(b_CSW_n),
.MODE(b_MODE),
.CD_IN(b_CD_IN),
.RAM_REQ(b_RAM_REQ),
.RAM_ACK_n(b_RAM_ACK_n),
.RAM_DOUT(b_RAM_DOUT),
.CD_OUT(b_CD_OUT),
.WAIT_n(b_WAIT_n),
.INT0_n(b_INT0_n),
.INT1_n(b_INT1_n),
.DREQ_n(b_DREQ_n),
.VMREQ_n(b_VMREQ_n),
.RAM_OE_n(b_RAM_OE_n),
.RAM_WE_n(b_RAM_WE_n),
.RAM_RFSH_n(b_RAM_RFSH_n),
.RAM_ADDR(b_RAM_ADDR),
.RAM_DIN(b_RAM_DIN),
.RAM_DIN_SIZE(b_RAM_DIN_SIZE),
.HS(b_HS),
.VS(b_VS),
.R(b_R),
.G(b_G),
.B(b_B),
.Ys(b_Ys),
.DCLK_EN(b_DCLK_EN),
.RESO(b_RESO),
.HSCN(b_HSCN),
.IL(b_IL),
.EO(b_EO),
.RESET_n(reset_n),
.CLK(clk90));
assign observe90[0]=b_CD_OUT[0] ^ b_WAIT_n ^ b_RAM_ADDR[0] ^ b_RAM_ADDR[8] ^ b_RAM_ADDR[16] ^ b_RAM_DIN[5] ^ b_RAM_DIN[13] ^ b_RAM_DIN[21] ^ b_RAM_DIN[29] ^ b_R[0] ^ b_G[3] ^ b_DCLK_EN;
assign observe90[1]=b_CD_OUT[1] ^ b_INT0_n ^ b_RAM_ADDR[1] ^ b_RAM_ADDR[9] ^ b_RAM_ADDR[17] ^ b_RAM_DIN[6] ^ b_RAM_DIN[14] ^ b_RAM_DIN[22] ^ b_RAM_DIN[30] ^ b_R[1] ^ b_G[4] ^ b_RESO[0];
assign observe90[2]=b_CD_OUT[2] ^ b_INT1_n ^ b_RAM_ADDR[2] ^ b_RAM_ADDR[10] ^ b_RAM_ADDR[18] ^ b_RAM_DIN[7] ^ b_RAM_DIN[15] ^ b_RAM_DIN[23] ^ b_RAM_DIN[31] ^ b_R[2] ^ b_B[0] ^ b_RESO[1];
assign observe90[3]=b_CD_OUT[3] ^ b_DREQ_n ^ b_RAM_ADDR[3] ^ b_RAM_ADDR[11] ^ b_RAM_DIN[0] ^ b_RAM_DIN[8] ^ b_RAM_DIN[16] ^ b_RAM_DIN[24] ^ b_RAM_DIN_SIZE[0] ^ b_R[3] ^ b_B[1] ^ b_RESO[2];
assign observe90[4]=b_CD_OUT[4] ^ b_VMREQ_n ^ b_RAM_ADDR[4] ^ b_RAM_ADDR[12] ^ b_RAM_DIN[1] ^ b_RAM_DIN[9] ^ b_RAM_DIN[17] ^ b_RAM_DIN[25] ^ b_RAM_DIN_SIZE[1] ^ b_R[4] ^ b_B[2] ^ b_HSCN;
assign observe90[5]=b_CD_OUT[5] ^ b_RAM_OE_n ^ b_RAM_ADDR[5] ^ b_RAM_ADDR[13] ^ b_RAM_DIN[2] ^ b_RAM_DIN[10] ^ b_RAM_DIN[18] ^ b_RAM_DIN[26] ^ b_RAM_DIN_SIZE[2] ^ b_G[0] ^ b_B[3] ^ b_IL;
assign observe90[6]=b_CD_OUT[6] ^ b_RAM_WE_n ^ b_RAM_ADDR[6] ^ b_RAM_ADDR[14] ^ b_RAM_DIN[3] ^ b_RAM_DIN[11] ^ b_RAM_DIN[19] ^ b_RAM_DIN[27] ^ b_HS ^ b_G[1] ^ b_B[4] ^ b_EO;
assign observe90[7]=b_CD_OUT[7] ^ b_RAM_RFSH_n ^ b_RAM_ADDR[7] ^ b_RAM_ADDR[15] ^ b_RAM_DIN[4] ^ b_RAM_DIN[12] ^ b_RAM_DIN[20] ^ b_RAM_DIN[28] ^ b_VS ^ b_G[2] ^ b_Ys;
endmodule
