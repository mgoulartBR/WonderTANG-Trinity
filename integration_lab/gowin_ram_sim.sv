`timescale 1ns/1ps
// SIMULATION ONLY. Minimal behavioral models for the exact configurations
// used by this Trinity diagnostic. Not vendor models, not synthesizable
// replacements and not proof of hardware collision or timing behavior.
module SDPB #(
 parameter READ_MODE=1'b0, BIT_WIDTH_0=32, BIT_WIDTH_1=32,
 parameter [2:0] BLK_SEL_0=0, BLK_SEL_1=0,
 parameter RESET_MODE="SYNC"
)(
 output reg [31:0] DO,
 input wire [31:0] DI,
 input wire CLKA,CEA,RESETA,CLKB,CEB,RESETB,OCE,
 input wire [2:0] BLKSELA,BLKSELB,
 input wire [13:0] ADA,ADB
);
 reg [31:0] mem[0:511];
 integer i;
 initial begin
  if(READ_MODE!=0||BIT_WIDTH_0!=32||BIT_WIDTH_1!=32||RESET_MODE!="SYNC")
   $fatal(1,"Unsupported SDPB configuration in diagnostic model");
  for(i=0;i<512;i=i+1)mem[i]=0;
  DO=0;
 end
 always @(posedge CLKA) if(CEA&&!RESETA&&BLKSELA==BLK_SEL_0)
   for(integer j=0;j<4;j=j+1)
    if(ADA[j])mem[ADA[13:5]][j*8+:8]<=DI[j*8+:8];
 always @(posedge CLKB) begin
  if(RESETB) DO<=0;
  else if(CEB&&OCE&&BLKSELB==BLK_SEL_1)DO<=mem[ADB[13:5]];
 end
endmodule

module DPB #(
 parameter READ_MODE0=1'b0, READ_MODE1=1'b0,
 parameter [1:0] WRITE_MODE0=0, WRITE_MODE1=0,
 parameter BIT_WIDTH_0=8, BIT_WIDTH_1=8,
 parameter [2:0] BLK_SEL_0=0, BLK_SEL_1=0,
 parameter RESET_MODE="SYNC"
)(
 output reg [15:0] DOA,DOB,
 input wire [15:0] DIA,DIB,
 input wire CLKA,OCEA,CEA,RESETA,WREA,
 input wire CLKB,OCEB,CEB,RESETB,WREB,
 input wire [2:0] BLKSELA,BLKSELB,
 input wire [13:0] ADA,ADB
);
 reg [7:0] mem[0:2047];
 integer i;
 initial begin
  if(READ_MODE0!=0||READ_MODE1!=0||WRITE_MODE0!=0||WRITE_MODE1!=0||
     BIT_WIDTH_0!=8||BIT_WIDTH_1!=8||RESET_MODE!="SYNC")
   $fatal(1,"Unsupported DPB configuration in diagnostic model");
  for(i=0;i<2048;i=i+1)mem[i]=0;
  DOA=0;DOB=0;
 end
 // The palette uses A read-only and B read/write. Same-address
 // simultaneous A/B write is deliberately outside this model's scope.
 always @(posedge CLKA) begin
  if(RESETA)DOA<=0;
  else if(CEA&&BLKSELA==BLK_SEL_0)begin
   if(WREA)mem[ADA[13:3]]<=DIA[7:0];
   else if(OCEA)DOA<={8'd0,mem[ADA[13:3]]};
  end
 end
 always @(posedge CLKB) begin
  if(RESETB)DOB<=0;
  else if(CEB&&BLKSELB==BLK_SEL_1)begin
   if(WREB)mem[ADB[13:3]]<=DIB[7:0];
   else if(OCEB)DOB<={8'd0,mem[ADB[13:3]]};
  end
 end
endmodule
