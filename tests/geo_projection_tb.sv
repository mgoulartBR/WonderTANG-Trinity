`timescale 1ns/1ps
module geo_projection_tb;
reg clk=0; always #5 clk=~clk;
reg rst=1, wr=0;
reg [4:0] addr=0;
reg [15:0] data=0;
wire [15:0] gx,gy,gz,dx,dy,dz;
wire [7:0] gf,df;
wire gb,gd,db,dd;
wire signed [15:0] unused_matrix;
geo3d_core_gold g(clk,rst,wr,addr,data,gx,gy,gz,gf,gb,gd);
geo3d_core d(.clk(clk),.rst(rst),.wr_en(wr),.wr_addr(addr),.wr_data(data),
 .sx(dx),.sy(dy),.zout(dz),.flags(df),.busy(db),.done_pulse(dd),
 .light_matrix_index(4'd0),.light_matrix_value(unused_matrix));
integer cycles=0,seed=43043,done_count=0,near_count=0,div_count=0,acc_count=0;
integer i,j,k;
always @(posedge clk)begin
 #1; cycles=cycles+1;
 if(!rst)begin
  if({gx,gy,gz,gf,gb,gd,g.state} !== {dx,dy,dz,df,db,dd,d.state})
   $fatal(1,"PROJECTION DIFF cycle=%0d state=%d ref=%h,%h,%h,%h dut=%h,%h,%h,%h",cycles,g.state,gx,gy,gz,gf,dx,dy,dz,df);
  if(g.state==6)begin
   div_count=div_count+1;
   if({g.ge,g.diff} !== {d.ge,d.diff})$fatal(1,"DIV DIFF");
  end
  if(g.state==7)acc_count=acc_count+1;
  if(gd)begin done_count=done_count+1;if(gf[0])near_count=near_count+1;end
 end
end
task put(input [4:0] a,input [15:0] v);
begin @(negedge clk);wr=1;addr=a;data=v;end
endtask
task wait_done;
integer n;
begin
 @(negedge clk);wr=0;n=0;
 while(!gd && n<100)begin @(negedge clk);n=n+1;end
 if(!gd)$fatal(1,"PROJECTION TIMEOUT");
end
endtask
initial begin
 repeat(4)@(negedge clk);rst=0;
 // Identity and randomized matrices, translations, screen centers, focal
 // distances, including extreme coordinates and near/overflow cases.
 for(i=0;i<1200;i=i+1)begin
  for(j=0;j<9;j=j+1)begin
   if(i%3==0)put(j,j%4==0?16'h4000:0);
   else put(j,$random(seed));
  end
  for(j=9;j<18;j=j+1)begin
   if(i%3==0)begin
    case(j)
     9,10,11:put(j,0);
     12:put(j,256);
     13:put(j,128);
     14:put(j,106);
     15:put(j,16);
     16:put(j,256);
     17:put(j,212);
    endcase
   end else put(j,$random(seed));
  end
  if(i%3==0)begin
   put(18,($random(seed)&1023)-512);
   put(19,($random(seed)&1023)-512);
   put(20,16+($random(seed)&1023));
  end else begin
   put(18,$random(seed));put(19,$random(seed));put(20,$random(seed));
  end
  wait_done;
 end
 if(done_count!=1200 || near_count==0 || div_count==0 || acc_count==0)
  $fatal(1,"PROJECTION COVERAGE");
 $display("PASS GEO_PROJECTION vertices=%0d near=%0d divider_cycles=%0d projection_axes=%0d cycles=%0d",done_count,near_count,div_count,acc_count,cycles);
 $finish;
end
endmodule
