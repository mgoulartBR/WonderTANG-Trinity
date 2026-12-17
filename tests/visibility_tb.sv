`timescale 1ns/1ps
module visibility_tb;
reg  reset_n=0;
reg  clk=0;
reg [13:0] screen_pos_x=0;
reg [8:0] screen_pos_y=0;
reg [7:0] pixel_pos_y=0;
reg  screen_v_active=0;
reg  screen_display_v_active=0;
reg  screen_h_active=0;
wire [17:0] vram_address_new,vram_address_old;
wire  vram_valid_new,vram_valid_old;
reg [31:0] vram_rdata=0;
reg  vram_interleave=0;
wire  selected_en_new,selected_en_old;
wire [5:0] selected_plane_num_new,selected_plane_num_old;
wire [31:0] selected_attribute_new,selected_attribute_old;
wire [4:0] selected_count_new,selected_count_old;
wire  start_info_collect_new,start_info_collect_old;
reg  clear_sprite_overmap=0;
reg  sprite_overmap_enable=0;
wire  sprite_overmap_new,sprite_overmap_old;
wire [4:0] sprite_overmap_id_new,sprite_overmap_id_old;
reg  clear_sprite_collision=0;
reg  sprite_mode2=0;
reg  reg_display_on=0;
reg  reg_sprite_disable=0;
reg  reg_sprite_magify=0;
reg  reg_sprite_16x16=0;
reg [17:7] reg_sprite_attribute_table_base=0;
reg  reg_sprite_nonR23_mode=0;
reg  reg_sprite_mode3=0;
reg  reg_sprite16_mode=0;
reg  reg_sprite_priority_shuffle=0;
always #5 clk=~clk;
vdp_sprite_select_visible_planes dut(.reset_n(reset_n),
 .clk(clk),
 .screen_pos_x(screen_pos_x),
 .screen_pos_y(screen_pos_y),
 .pixel_pos_y(pixel_pos_y),
 .screen_v_active(screen_v_active),
 .screen_display_v_active(screen_display_v_active),
 .screen_h_active(screen_h_active),
 .vram_address(vram_address_new),
 .vram_valid(vram_valid_new),
 .vram_rdata(vram_rdata),
 .vram_interleave(vram_interleave),
 .selected_en(selected_en_new),
 .selected_plane_num(selected_plane_num_new),
 .selected_attribute(selected_attribute_new),
 .selected_count(selected_count_new),
 .start_info_collect(start_info_collect_new),
 .clear_sprite_overmap(clear_sprite_overmap),
 .sprite_overmap_enable(sprite_overmap_enable),
 .sprite_overmap(sprite_overmap_new),
 .sprite_overmap_id(sprite_overmap_id_new),
 .clear_sprite_collision(clear_sprite_collision),
 .sprite_mode2(sprite_mode2),
 .reg_display_on(reg_display_on),
 .reg_sprite_disable(reg_sprite_disable),
 .reg_sprite_magify(reg_sprite_magify),
 .reg_sprite_16x16(reg_sprite_16x16),
 .reg_sprite_attribute_table_base(reg_sprite_attribute_table_base),
 .reg_sprite_nonR23_mode(reg_sprite_nonR23_mode),
 .reg_sprite_mode3(reg_sprite_mode3),
 .reg_sprite16_mode(reg_sprite16_mode),
 .reg_sprite_priority_shuffle(reg_sprite_priority_shuffle));
vdp_sprite_select_visible_planes_gold gold(.reset_n(reset_n),
 .clk(clk),
 .screen_pos_x(screen_pos_x),
 .screen_pos_y(screen_pos_y),
 .pixel_pos_y(pixel_pos_y),
 .screen_v_active(screen_v_active),
 .screen_display_v_active(screen_display_v_active),
 .screen_h_active(screen_h_active),
 .vram_address(vram_address_old),
 .vram_valid(vram_valid_old),
 .vram_rdata(vram_rdata),
 .vram_interleave(vram_interleave),
 .selected_en(selected_en_old),
 .selected_plane_num(selected_plane_num_old),
 .selected_attribute(selected_attribute_old),
 .selected_count(selected_count_old),
 .start_info_collect(start_info_collect_old),
 .clear_sprite_overmap(clear_sprite_overmap),
 .sprite_overmap_enable(sprite_overmap_enable),
 .sprite_overmap(sprite_overmap_old),
 .sprite_overmap_id(sprite_overmap_id_old),
 .clear_sprite_collision(clear_sprite_collision),
 .sprite_mode2(sprite_mode2),
 .reg_display_on(reg_display_on),
 .reg_sprite_disable(reg_sprite_disable),
 .reg_sprite_magify(reg_sprite_magify),
 .reg_sprite_16x16(reg_sprite_16x16),
 .reg_sprite_attribute_table_base(reg_sprite_attribute_table_base),
 .reg_sprite_nonR23_mode(reg_sprite_nonR23_mode),
 .reg_sprite_mode3(reg_sprite_mode3),
 .reg_sprite16_mode(reg_sprite16_mode),
 .reg_sprite_priority_shuffle(reg_sprite_priority_shuffle));
integer i,checks=0,selections=0,overmaps=0,requests=0,seed=18931;
task compare; begin
 if(vram_address_new !== vram_address_old) $fatal(1,"vram_address cycle=%d new=%h old=%h",i,vram_address_new,vram_address_old);
 if(vram_valid_new !== vram_valid_old) $fatal(1,"vram_valid cycle=%d new=%h old=%h",i,vram_valid_new,vram_valid_old);
 if(selected_en_new !== selected_en_old) $fatal(1,"selected_en cycle=%d new=%h old=%h",i,selected_en_new,selected_en_old);
 if(selected_plane_num_new !== selected_plane_num_old) $fatal(1,"selected_plane_num cycle=%d new=%h old=%h",i,selected_plane_num_new,selected_plane_num_old);
 if(selected_attribute_new !== selected_attribute_old) $fatal(1,"selected_attribute cycle=%d new=%h old=%h",i,selected_attribute_new,selected_attribute_old);
 if(selected_count_new !== selected_count_old) $fatal(1,"selected_count cycle=%d new=%h old=%h",i,selected_count_new,selected_count_old);
 if(start_info_collect_new !== start_info_collect_old) $fatal(1,"start_info_collect cycle=%d new=%h old=%h",i,start_info_collect_new,start_info_collect_old);
 if(sprite_overmap_new !== sprite_overmap_old) $fatal(1,"sprite_overmap cycle=%d new=%h old=%h",i,sprite_overmap_new,sprite_overmap_old);
 if(sprite_overmap_id_new !== sprite_overmap_id_old) $fatal(1,"sprite_overmap_id cycle=%d new=%h old=%h",i,sprite_overmap_id_new,sprite_overmap_id_old);
checks=checks+1; end endtask
initial begin
 repeat(4) @(negedge clk); reset_n=1;
 for(i=0;i<320000;i=i+1) begin
  @(negedge clk);
  reset_n=(i%65536!=0);
  screen_pos_x=i[13:0];
  if(i%13==0) screen_pos_x=$random(seed);
  if(i%128==0) begin screen_pos_y=$random(seed); pixel_pos_y=$random(seed); end
  screen_v_active=(i%61!=0); screen_display_v_active=(i%71!=0); screen_h_active=(i%83!=0);
  vram_rdata=$random(seed); if(i%4==0) vram_rdata[7:0]=pixel_pos_y-i[2:0];
  if(i%8192==0 || i%37==0) begin
   vram_interleave=$random(seed); sprite_mode2=$random(seed); reg_sprite_mode3=$random(seed);
   reg_sprite16_mode=$random(seed); reg_sprite_nonR23_mode=$random(seed);
   reg_sprite_16x16=$random(seed); reg_sprite_magify=$random(seed);
   reg_sprite_priority_shuffle=$random(seed); reg_sprite_attribute_table_base=$random(seed);
  end
  reg_display_on=(i%97!=0); reg_sprite_disable=(i%101==0);
  sprite_overmap_enable=1; clear_sprite_overmap=(i%239==0); clear_sprite_collision=(i%137==0);
  #1; compare;
  @(posedge clk); #1; compare;
  if(selected_en_new) selections=selections+1;
  if(sprite_overmap_new) overmaps=overmaps+1;
  if(vram_valid_new) requests=requests+1;
 end
 // Directed sprite overflow: mode 1, more than four visible planes.
 @(negedge clk);reset_n=0;
 repeat(4) @(negedge clk);
 reset_n=1; screen_pos_y=0; pixel_pos_y=0;
 screen_v_active=1; screen_display_v_active=1; screen_h_active=1;
 reg_display_on=1; reg_sprite_disable=0; vram_interleave=0;
 sprite_mode2=0; reg_sprite_mode3=0; reg_sprite16_mode=0;
 reg_sprite_nonR23_mode=0; reg_sprite_16x16=0; reg_sprite_magify=0;
 reg_sprite_priority_shuffle=0; reg_sprite_attribute_table_base=0;
 sprite_overmap_enable=1; clear_sprite_overmap=0; vram_rdata=0;
 for(i=0;i<2048;i=i+1)begin
  @(negedge clk);screen_pos_x=i;
  #1;compare;
  @(posedge clk);#1;compare;
  if(sprite_overmap_new)overmaps=overmaps+1;
 end
 if(overmaps==0)$fatal(1,"no directed sprite overmap");
 if(selections==0 || requests==0) $fatal(1,"insufficient stimulus");
 $display("PASS V9968_VISIBILITY checks=%d selections=%d overmap_cycles=%d requests=%d",checks,selections,overmaps,requests);
 $finish; end
endmodule
