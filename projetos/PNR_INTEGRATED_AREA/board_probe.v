// AREA/TIMING PROBE ONLY. DO NOT PROGRAM. RGB and quiescence are placeholders.
// WonderTANG 1.01c + Geo3D v2.0 port candidate. Not yet synthesized or validated on hardware.
// Original licenses retained below. Geo3D wiring from Alex Moncks/HRA! (MIT).
// -----------------------------------------------------------------------------
//	tangnano20k_vdp_cartridge_wtall.v
//	Copyright (C) 2025 Albert Herranz
//
//  Based on Shinobu Hashimoto port of HRA! TangCartMSX:
//	tangnano20k_vdp_cartridge_tncart_rev1.v
//	Copyright (C)2025 Takayuki Hara (HRA!)
//	
//	 Permission is hereby granted, free of charge, to any person obtaining a 
//	copy of this software and associated documentation files (the "Software"), 
//	to deal in the Software without restriction, including without limitation 
//	the rights to use, copy, modify, merge, publish, distribute, sublicense, 
//	and/or sell copies of the Software, and to permit persons to whom the 
//	Software is furnished to do so, subject to the following conditions:
//	
//	The above copyright notice and this permission notice shall be included in 
//	all copies or substantial portions of the Software.
//	
//	The Software is provided "as is", without warranty of any kind, express or 
//	implied, including but not limited to the warranties of merchantability, 
//	fitness for a particular purpose and noninfringement. In no event shall the 
//	authors or copyright holders be liable for any claim, damages or other 
//	liability, whether in an action of contract, tort or otherwise, arising 
//	from, out of or in connection with the Software or the use or other dealings 
//	in the Software.
// -----------------------------------------------------------------------------

module tangnano20k_vdp_cartridge (
	input			clk27m,			// PIN04
	input			clk4m,
	input			slot_rd_n,
	input			slot_wr_n,
	output			slot_wait,
	output			slot_intr,
	output			slot_data_dir,
	inout	[7:0]	slot_d,
	output			slot_busdir_n,
	output	[2:0]	buf_cs,
	input	[7:0]	buf_d,

	input			dipsw,			//
	input	[1:0]	button,			//	PIN87, 88	KEY2, KEY1

	// HDMI
	output			O_tmds_clk_p,	//	(PIN33/34)
	output			O_tmds_clk_n,	//	dummy
	output	[2:0]	O_tmds_data_p,	//	(PIN39/40), (PIN37/38), (PIN35/36)
	output	[2:0]	O_tmds_data_n,	//	dummy

    // SDRAM
	output			O_sdram_clk,
	output			O_sdram_cke,
	output			O_sdram_cs_n,	// chip select
	output			O_sdram_ras_n,	// row address select
	output			O_sdram_cas_n,	// columns address select
	output			O_sdram_wen_n,	// write enable
	inout	[31:0]	IO_sdram_dq,	// 32 bit bidirectional data bus
	output	[10:0]	O_sdram_addr,	// 11 bit multiplexed address bus
	output	[ 1:0]	O_sdram_ba,		// two banks
	output	[ 3:0]	O_sdram_dqm		// data mask
);
	reg				ff_reset_n0 = 1'b0;
	reg				ff_reset_n1 = 1'b0;
	reg				ff_reset_n2_1 = 1'b0;
	reg				ff_reset_n2_2 = 1'b0;
	reg				ff_dvi_lock_n0 = 1'b0;
	reg				ff_dvi_lock_n1 = 1'b0;
	wire			reset_n;
	wire			reset_n2;

	wire			dvi_serial_clk;		//	213.75MHz
	wire			dvi_rgb_clk;		//	42.75MHz
	wire			dvi_clk_lock;

	wire			clk85m;				//	85.5MHz
	wire			clk85m_p;			//	85.5MHz (180deg phase shift)
	wire			clk85m_lock;
	wire clk42g; // Geo3D engine: PLL base CLKOUTD, phase-related to clk85m

	wire			slot_reset_n;

	wire [7:0] w_bus_address;
	wire			w_bus_ioreq;
	wire			w_bus_write;
	wire			w_bus_valid;
	wire			w_bus_ready;
	wire	[7:0]	w_bus_wdata;
	wire	[7:0]	w_bus_rdata;
	wire			w_bus_rdata_en;

	wire			w_bus_vdp_ioreq;
	wire			w_bus_vdp_ready;
	wire	[7:0]	w_bus_vdp_rdata;
	wire			w_bus_vdp_rdata_en;

	wire			w_sdram_init_busy;

	wire	[22:2]	w_sdram_address;
	wire			w_sdram_write;
	wire			w_sdram_valid;
	wire			w_sdram_refresh;
	wire	[31:0]	w_sdram_wdata;
	wire	[3:0]	w_sdram_wdata_mask;
	wire	[31:0]	w_sdram_rdata;
	wire			w_sdram_rdata_en;

	// v82: registered video bundle (clk85m) in front of the DVI IP
	reg				w_video_de;
	reg				w_video_hs;
	reg				w_video_vs;
	reg		[7:0]	w_video_r;
	reg		[7:0]	w_video_g;
	reg		[7:0]	w_video_b;

	wire			w_pulse0;
	wire			w_pulse1;
	wire			w_pulse2;
	wire			w_pulse3;
	wire			w_pulse4;
	wire			w_pulse5;
	wire			w_pulse6;
	wire			w_pulse7;
	wire			w_wr;
	wire			w_sending;
	wire	[7:0]	w_red;
	wire	[7:0]	w_green;
	wire	[7:0]	w_blue;
	wire			w_int_n;

	wire			ws2812_led;						// dummy

	wire w_slot_wait,selected_valid,selected90;
	assign slot_wait		= w_sdram_init_busy | w_slot_wait;

	always @( posedge clk85m ) begin
		ff_reset_n0		<= slot_reset_n & clk85m_lock & dvi_clk_lock;
		ff_reset_n1		<= ff_reset_n0;
		ff_reset_n2_1	<= ff_reset_n1;

		// v84: keep DVI link alive across MSX slot_reset_n pulses/bounce;
		// only re-run quiet reset release when PLL locks drop.
		ff_dvi_lock_n0	<= clk85m_lock & dvi_clk_lock;
		ff_dvi_lock_n1	<= ff_dvi_lock_n0;
		ff_reset_n2_2	<= ff_dvi_lock_n1;
	end

	assign reset_n	= ff_reset_n2_1;
	assign reset_n2	= ff_reset_n2_2;
    
    // v76: quiet reset release for CLKDIV + the four OSER10 of the DVI IP.
    // The HCLK is stopped by DHCEN, resets are released with no FCLK/PCLK
    // edge, then the clock restarts for all of them on the same edge.
    // dvi_reset_clk (separate PLL output, phase 0) now only launches CE.
    wire dvi_reset_clk;
    wire dvi_reset_n, dvi_hclk_stop, dvi_reset_ready;
    wire dvi_fclk;                       // gated 213.75MHz HCLK
    trinity_dvi_quiet_reset u_dvi_quiet(.clk(clk85m),.req_n(reset_n2),.hclk_ref(dvi_reset_clk),
        .dvi_rst_n(dvi_reset_n),.hclk_stop(dvi_hclk_stop),.ready(dvi_reset_ready));
    DHCEN u_dhcen_tmds(.CLKIN(dvi_serial_clk),.CE(dvi_hclk_stop),.CLKOUT(dvi_fclk));


	// --------------------------------------------------------------------
	//	clocks
	// --------------------------------------------------------------------

    // DVI TX IP clock requirements
	// serial_clk : rgb_clk * 5
	// rgb_clk    : video input pixel clock (10-80MHz, default 40MHz)

	// we use 2.5 * 85.5MHz = 213.75MHz for serial_clk and 213.75 / 5 = 42.75MHz for rgb_clk

    /* 42.75MHz = 213.75MHz / 5 */
    CLKDIV u_div_tmds (
        .CLKOUT(dvi_rgb_clk),    // 42.75MHz
        .HCLKIN(dvi_fclk),       // 213.75MHz, gated by DHCEN (v76)
        .RESETN(dvi_reset_n),    // v76: same quiet release as the OSER10
        .CALIB(1'b0)
    );
    defparam u_div_tmds.DIV_MODE = "5";
    defparam u_div_tmds.GSREN = "false";

    /* 213.75MHz = 85.5MHz * 5 / 2 */
	rPLL u_pll_tmds (
		.CLKOUT(dvi_serial_clk), // 213.75MHz unchanged
		.LOCK(dvi_clk_lock),
		.CLKOUTP(dvi_reset_clk), // phase 0 degrees; reset only
		.CLKOUTD(),
		.CLKOUTD3(),
		.RESET(1'b0),
		.RESET_P(1'b0),
		.CLKIN(clk85m),          // 85.5MHz
		.CLKFB(1'b0),
		.FBDSEL({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
		.IDSEL({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
		.ODSEL({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
		.PSDA({1'b0,1'b0,1'b0,1'b0}),
		.DUTYDA({1'b0,1'b0,1'b0,1'b0}),
		.FDLY({1'b0,1'b0,1'b0,1'b0})
	);

	defparam u_pll_tmds.FCLKIN = "85.5";
	defparam u_pll_tmds.DYN_IDIV_SEL = "false";
	defparam u_pll_tmds.IDIV_SEL = 1;
	defparam u_pll_tmds.DYN_FBDIV_SEL = "false";
	defparam u_pll_tmds.FBDIV_SEL = 4;
	defparam u_pll_tmds.DYN_ODIV_SEL = "false";
	defparam u_pll_tmds.ODIV_SEL = 4;
	defparam u_pll_tmds.PSDA_SEL = "0000";
	defparam u_pll_tmds.DYN_DA_EN = "false";
	defparam u_pll_tmds.DUTYDA_SEL = "1000";
	defparam u_pll_tmds.CLKOUT_FT_DIR = 1'b1;
	defparam u_pll_tmds.CLKOUTP_FT_DIR = 1'b1;
	defparam u_pll_tmds.CLKOUT_DLY_STEP = 0;
	defparam u_pll_tmds.CLKOUTP_DLY_STEP = 0;
	defparam u_pll_tmds.CLKFB_SEL = "internal";
	defparam u_pll_tmds.CLKOUT_BYPASS = "false";
	defparam u_pll_tmds.CLKOUTP_BYPASS = "false";
	defparam u_pll_tmds.CLKOUTD_BYPASS = "false";
	defparam u_pll_tmds.DYN_SDIV_SEL = 2;
	defparam u_pll_tmds.CLKOUTD_SRC = "CLKOUT";
	defparam u_pll_tmds.CLKOUTD3_SRC = "CLKOUT";
	defparam u_pll_tmds.DEVICE = "GW2AR-18C";

    /* 85.5MHz = 27MHz * (18+1) / (5+1) = 27 * 19 / 6 = 85.5MHz */
    rPLL u_pll_base (
        .CLKOUT(clk85m),     // 85.5MHz 
        .LOCK(clk85m_lock),
        .CLKOUTP(clk85m_p),
        .CLKOUTD(clk42g),
        .CLKOUTD3(),
        .RESET(1'b0),
        .RESET_P(1'b0),
        .CLKIN(clk27m),      // 27MHz
        .CLKFB(1'b0),
        .FBDSEL({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .IDSEL({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .ODSEL({1'b0,1'b0,1'b0,1'b0,1'b0,1'b0}),
        .PSDA({1'b0,1'b0,1'b0,1'b0}),
        .DUTYDA({1'b0,1'b0,1'b0,1'b0}),
        .FDLY({1'b1,1'b1,1'b1,1'b1})
    );

    defparam u_pll_base.FCLKIN = "27";
    defparam u_pll_base.DYN_IDIV_SEL = "false";
    defparam u_pll_base.IDIV_SEL = 5;
    defparam u_pll_base.DYN_FBDIV_SEL = "false";
    defparam u_pll_base.FBDIV_SEL = 18;
    defparam u_pll_base.DYN_ODIV_SEL = "false";
    defparam u_pll_base.ODIV_SEL = 8;
    defparam u_pll_base.PSDA_SEL = "1000";
    defparam u_pll_base.DYN_DA_EN = "false";
    defparam u_pll_base.DUTYDA_SEL = "1000";
    defparam u_pll_base.CLKOUT_FT_DIR = 1'b1;
    defparam u_pll_base.CLKOUTP_FT_DIR = 1'b1;
    defparam u_pll_base.CLKOUT_DLY_STEP = 0;
    defparam u_pll_base.CLKOUTP_DLY_STEP = 0;
    defparam u_pll_base.CLKFB_SEL = "internal";
    defparam u_pll_base.CLKOUT_BYPASS = "false";
    defparam u_pll_base.CLKOUTP_BYPASS = "false";
    defparam u_pll_base.CLKOUTD_BYPASS = "false";
    defparam u_pll_base.DYN_SDIV_SEL = 2;
    defparam u_pll_base.CLKOUTD_SRC = "CLKOUT";
    defparam u_pll_base.CLKOUTD3_SRC = "CLKOUT";
    defparam u_pll_base.DEVICE = "GW2AR-18C";

	// --------------------------------------------------------------------
	// MSX slot interface and auxiliary signals
	// --------------------------------------------------------------------
	msx_slot_trinity #(.WAIT_ENABLE(1)) u_msx_slot (
        .selected_valid(selected_valid), .selected90(selected90),
        .p_slot_wait(w_slot_wait),
		.clk				( clk85m					),
		.initial_busy		( w_sdram_init_busy			),
		.p_slot_reset_n		( slot_reset_n				),
		.p_slot_wr_n		( slot_wr_n					),
		.p_slot_rd_n		( slot_rd_n					),
		.p_slot_data		( slot_d					),
		.p_slot_int			( slot_intr					),
		.p_slot_data_dir	( slot_data_dir				),
		.p_busdir_n         ( slot_busdir_n			    ),
		.int_n				( w_int_n					),
		.p_buf_cs			( buf_cs					),
		.p_buf_d			( buf_d						),
		.bus_address		( w_bus_address				),
		.bus_ioreq			( w_bus_ioreq				),
		.bus_write			( w_bus_write				),
		.bus_valid			( w_bus_valid				),
		.bus_ready			( w_bus_ready				),
		.bus_wdata			( w_bus_wdata				),
		.bus_rdata			( w_bus_rdata				),
		.bus_rdata_en		( w_bus_rdata_en			),
		.dipsw (1'b0)
	);

	// --------------------------------------------------------------------
	//	geo3d coprocessor (ports base+5 / base+7)
	// --------------------------------------------------------------------
	wire			w_geo_hit;
	wire			w_geo_ready;
	wire	[7:0]	w_geo_rdata;
	wire			w_geo_rdata_en;
	wire			w_geo_cmd_wr;
	wire	[5:0]	w_geo_cmd_num;
	wire	[7:0]	w_geo_cmd_data;
	wire			w_geo_cmd_ce;
	wire			w_geo_run_busy;

	
    // Integrated datapath: real cores and shared physical SDRAM.
    wire mode90,mode90_req,run68,run90,switch_safe,route_ioreq,route_valid,conflict;
    wire reset68_n=reset_n&&run68;
    wire core_reset_n=reset_n&&run90;
    wire [2:0] legacy_address;
    wire legacy_ioreq,legacy_write_cpu,legacy_valid_cpu,legacy_ready,legacy_rvalid_cpu;
    wire [7:0] legacy_wdata,legacy_rdata_cpu;
    wire raw_valid68,raw_refresh68,legacy_valid,legacy_refresh,legacy_write,legacy_rvalid;
    wire [15:0] legacy_word;
    wire [31:0] legacy_data,legacy_rdata;
    wire [3:0] legacy_mask;
    assign legacy_valid=reset68_n&&raw_valid68;
    assign legacy_refresh=reset68_n&&raw_refresh68;
    wire csr_n,csw_n,busy90,wait_n;
    wire [3:0] mode;
    wire [7:0] cd_in,cd_out;
    wire int68_n,int0_n,int1_n,dreq_n,vmreq_n,hs68,vs68,de68,hs90,vs90,ys90,dclk_en,hscn,il,eo;
    wire [7:0] r68,g68,b68;
    wire [4:0] r90,g90,b90;
    wire [2:0] reso;
    wire oe_n,we_n,rfsh_n,ack_n;
    wire [18:0] addr;
    wire [31:0] din,dout;
    wire [2:0] size;
    wire req_valid,req_ready,req_write,req_refresh,req_burst2,done;
    wire [20:0] req_word;
    wire [31:0] req_data0,req_data1,rdata0,rdata1;
    wire [3:0] req_mask0,req_mask1;
    wire backend_ready,backend_done,backend_rvalid,backend_valid,backend_refresh,backend_write,backend_burst2;
    wire [20:0] backend_word;
    wire [31:0] backend_data0,backend_data1,backend_rdata0,backend_rdata1;
    wire [3:0] backend_mask0,backend_mask1;
    wire legacy_missed;
    // Area probe only: quiescence incomplete (no cache/CMD state checks).
    wire quiescent=backend_ready&&!backend_done&&!legacy_valid&&!legacy_refresh&&!req_valid&&ack_n&&!busy90&&!w_geo_run_busy&&!w_geo_cmd_ce;
    wire select_initial_busy;
    trinity_boot_ready u_boot_ready(.clk(clk85m),.reset_n(reset_n),
      .raw_busy(w_sdram_init_busy),.initial_busy(select_initial_busy));
    trinity_auto_boot u_select(.clk(clk85m),.reset_n(reset_n),.initial_busy(select_initial_busy),
      .new_session(button[0]&&!w_slot_wait&&!w_bus_ioreq),.quiescent(quiescent),.mode90(mode90),.bus_valid(w_bus_valid),
      .bus_ioreq(w_bus_ioreq),.bus_address(w_bus_address),.route_ioreq(route_ioreq),.route_valid(route_valid),
      .conflict(conflict),.selected_valid(selected_valid),.selected90(selected90),.run68(run68),.run90(run90),
      .switch_safe(switch_safe),.mode90_req(mode90_req));
    trinity_cpu_router u_router(.clk(clk85m),.reset_n(reset_n),.bus_address(w_bus_address),.bus_wdata(w_bus_wdata),
      .bus_ioreq(route_ioreq),.bus_write(w_bus_write),.bus_valid(route_valid),.bus_ready(w_bus_ready),
      .bus_rdata_en(w_bus_rdata_en),.bus_rdata(w_bus_rdata),.legacy_address(legacy_address),.legacy_ioreq(legacy_ioreq),
      .legacy_write(legacy_write_cpu),.legacy_valid(legacy_valid_cpu),.legacy_wdata(legacy_wdata),
      .legacy_ready(legacy_ready),.legacy_rdata_en(legacy_rvalid_cpu),.legacy_rdata(legacy_rdata_cpu),
      .csr_n(csr_n),.csw_n(csw_n),.mode(mode),.cd_in(cd_in),.cd_out(cd_out),.wait_n(wait_n),.busy90(busy90));
    reg [3:0] tick16;
    reg [2:0] tick6;
    always @(posedge clk85m) begin
        if (!core_reset_n) begin
            tick16 <= 4'd0;
            tick6  <= 3'd0;
        end else begin
            tick16 <= tick16 + 4'd1;
            tick6  <= (tick6 == 3'd5) ? 3'd0 : (tick6 + 3'd1);
        end
    end
    wire ce21     = (tick16[1:0] == 2'd0);
    wire ce14     = (tick6 == 3'd0);
    wire mem_slot = (tick16 == 4'd2);
    wire raw_de90,tg90;
    T9990 u_v9990(.RESET_n(core_reset_n),.CLK(clk85m),.CLK_21M_EN(ce21),.CLK_14M_EN(ce14),.CLK_25M_EN(button[1]),
      .CSR_n(csr_n),.CSW_n(csw_n),.MODE(mode),.CD_IN(cd_in),.CD_OUT(cd_out),.WAIT_n(wait_n),
      .INT0_n(int0_n),.INT1_n(int1_n),.DREQ_n(dreq_n),.VMREQ_n(vmreq_n),
      .RAM_REQ(mem_slot),.RAM_ACK_n(ack_n),.RAM_OE_n(oe_n),.RAM_WE_n(we_n),.RAM_RFSH_n(rfsh_n),
      .RAM_ADDR(addr),.RAM_DIN(din),.RAM_DIN_SIZE(size),.RAM_DOUT(dout),
      .HS(hs90),.VS(vs90),.R(r90),.G(g90),.B(b90),.Ys(ys90),.DCLK_EN(dclk_en),.RESO(reso),.HSCN(hscn),.IL(il),.EO(eo),.VIDEO_DE_RAW(raw_de90),.VIDEO_TG_EN(tg90));
    vram90_refresh_adapter u_adapter(.clk(clk85m),.reset_n(core_reset_n),.oe_n(oe_n),.we_n(we_n),.rfsh_n(rfsh_n),
      .addr(addr),.din(din),.size(size),.ack_n(ack_n),.dout(dout),.req_valid(req_valid),.req_ready(req_ready),
      .req_word(req_word),.req_write(req_write),.req_refresh(req_refresh),.req_burst2(req_burst2),
      .req_data0(req_data0),.req_data1(req_data1),.req_mask0(req_mask0),.req_mask1(req_mask1),
      .done(done),.rdata0(rdata0),.rdata1(rdata1));
    trinity_memory_arbiter u_arb(.clk(clk85m),.reset_n(reset_n),.mode90_req(mode90_req),.switch_safe(switch_safe),
      .idle90(ack_n),.mode90(mode90),.legacy_missed(legacy_missed),.legacy_valid(legacy_valid),
      .legacy_refresh(legacy_refresh),.legacy_write(legacy_write),.legacy_word(legacy_word),
      .legacy_data(legacy_data),.legacy_mask(legacy_mask),.legacy_rvalid(legacy_rvalid),.legacy_rdata(legacy_rdata),
      .req90_valid(req_valid),.req90_refresh(req_refresh),.req90_write(req_write),.req90_burst2(req_burst2),
      .req90_word(req_word),.req90_data0(req_data0),.req90_data1(req_data1),.req90_mask0(req_mask0),.req90_mask1(req_mask1),
      .req90_ready(req_ready),.done90(done),.rdata90_0(rdata0),.rdata90_1(rdata1),
      .backend_ready(backend_ready),.backend_done(backend_done),.backend_rvalid(backend_rvalid),
      .backend_rdata0(backend_rdata0),.backend_rdata1(backend_rdata1),
      .backend_valid(backend_valid),.backend_refresh(backend_refresh),.backend_write(backend_write),.backend_burst2(backend_burst2),
      .backend_word(backend_word),.backend_data0(backend_data0),.backend_data1(backend_data1),
      .backend_mask0(backend_mask0),.backend_mask1(backend_mask1));
    // Progressive low-scan bridge. Select the SAME two upscan RAMs
    // used by V9968; VDP68 is held reset while VDP90 owns the RAMs.
    wire video90_enable=core_reset_n&&tg90&&!hscn&&!il;
    wire line90,frame90,px90,visible90;
    wire [9:0] vid_addr0,vid_addr1;
    wire vid_re0,vid_re1,vid_we0,vid_we1;
    wire [23:0] vid_d,vid_q0,vid_q1,rgb90;
    wire hs90_up,vs90_up,de90_up,ce90_up;
    trinity_v9990_video_ingress u_video_ingress(.clk(clk85m),.reset_n(video90_enable),
      .dclk_en(dclk_en),.raw_de(raw_de90),.hs_in(hs90),.vs_in(vs90),
      .line_start(line90),.vsync(frame90),.pixel_ce(px90),.de(visible90));
    trinity_v9990_scanbridge u_video_bridge(.clk(clk85m),.reset_n(video90_enable),
      .src_line_start(line90),.src_vsync(frame90),.src_pixel_ce(px90),.src_de(visible90),
      .src_rgb({r90,g90,b90}),.addr0(vid_addr0),.addr1(vid_addr1),
      .re0(vid_re0),.re1(vid_re1),.we0(vid_we0),.we1(vid_we1),.ram_d(vid_d),
      .q0(vid_q0),.q1(vid_q1),.pixel_ce(ce90_up),.hs(hs90_up),.vs(vs90_up),
      .de(de90_up),.rgb(rgb90));
    // High-scan/interlace still use the old raw area probe, NOT a
    // claim of HDMI compatibility. Keep all diagnostics observable.
    wire fallback90=hscn||il;
    wire [7:0] observe90={dreq_n,vmreq_n,dclk_en,reso,hscn,il} ^ {5'd0,eo,conflict,legacy_missed};
    // v82: the mode mux feeds a register stage; the DVI IP's TMDS encoders
    // then start from a clk85m register instead of the scanbridge DE
    // compare + this mux (V81: -0.588..-1.801 ns into sel_xnor, 11.696 ns
    // relation clk85m -> dvi_rgb_clk). All six signals get the same one
    // clk85m delay, so their mutual alignment is unchanged.
    always @(posedge clk85m) begin
        w_video_hs <= mode90?(fallback90?hs90:hs90_up):hs68;
        w_video_vs <= mode90?(fallback90?vs90:vs90_up):vs68;
        w_video_de <= mode90?(fallback90?ys90:de90_up):de68;
        w_video_r  <= mode90?((fallback90?{r90,r90[4:2]}:rgb90[23:16])^(button[1]?observe90:8'd0)):r68;
        w_video_g  <= mode90?(fallback90?{g90,g90[4:2]}:rgb90[15:8]):g68;
        w_video_b  <= mode90?(fallback90?{b90,b90[4:2]}:rgb90[7:0]):b68;
    end
    assign w_int_n=mode90?(int0_n&&int1_n):int68_n;

	geo3d_bus #(.MODEL_AW(10)) u_geo3d (
		.clk				( clk85m					),
		.clk_eng			( clk42g					),
		.reset_n			( reset68_n ),
		.bus_address		( legacy_address				),
		.bus_ioreq			( legacy_ioreq				),
		.bus_write			( legacy_write_cpu				),
		.bus_valid			( legacy_valid_cpu				),
		.bus_wdata			( legacy_wdata				),
		.hit				( w_geo_hit					),
		.bus_ready			( w_geo_ready				),
		.bus_rdata			( w_geo_rdata				),
		.bus_rdata_en		( w_geo_rdata_en			),
		.cmd_wr				( w_geo_cmd_wr				),
		.cmd_num			( w_geo_cmd_num				),
		.cmd_data			( w_geo_cmd_data			),
		.cmd_ce				( w_geo_cmd_ce				),
		.run_busy			( w_geo_run_busy			)
	);

	assign legacy_rdata_cpu = w_geo_rdata_en ? w_geo_rdata : w_bus_vdp_rdata;
	assign legacy_rvalid_cpu	= w_bus_vdp_rdata_en | w_geo_rdata_en;
	assign legacy_ready		= w_geo_hit ? w_geo_ready: w_bus_vdp_ready;

	// --------------------------------------------------------------------
	//	V9958 clone
	// --------------------------------------------------------------------
	vdp #(.CACHE_BITS(1),.SHARED_VIDEO(1)) u_v9958 (
        .shared_mode(mode90), .shared_addr0(vid_addr0), .shared_addr1(vid_addr1),
        .shared_re0(vid_re0), .shared_re1(vid_re1), .shared_we0(vid_we0), .shared_we1(vid_we1),
        .shared_d(vid_d), .shared_q0(vid_q0), .shared_q1(vid_q1),
		.reset_n			( reset68_n ),
		.clk				( clk85m				),
		.initial_busy		( w_sdram_init_busy		),
		.bus_address		( legacy_address			),
		.bus_ioreq			( legacy_ioreq			),
		.bus_write			( legacy_write_cpu			),
		.bus_valid			( legacy_valid_cpu & ~w_geo_hit			),
		.bus_ready			( w_bus_vdp_ready		),
		.bus_wdata			( legacy_wdata			),
		.bus_rdata			( w_bus_vdp_rdata		),
		.bus_rdata_en		( w_bus_vdp_rdata_en	),
		.int_n				( int68_n				),
		.vram_address		( legacy_word	),
		.vram_write			( legacy_write			),
		.vram_valid			( raw_valid68			),
		.vram_wdata			( legacy_data			),
		.vram_wdata_mask	( legacy_mask	),
		.vram_rdata			( legacy_rdata			),
		.vram_rdata_en		( legacy_rvalid		),
		.vram_refresh		( raw_refresh68		),
		.display_hs			( hs68			),
		.display_vs			( vs68			),
		.display_en			( de68			),
		.display_r			( r68				),
		.display_g			( g68				),
		.display_b			( b68				),
		.ext_cmd_wr (w_geo_cmd_wr),
		.ext_cmd_num (w_geo_cmd_num),
		.ext_cmd_data (w_geo_cmd_data),
		.ext_cmd_ce (w_geo_cmd_ce),
		.force_highspeed	( CONFIG_BOARD::FORCE_HIGHSPEED ? 1'b1 : 1'b0 ),
		.button				( 2'b00					),
		.pulse0				( w_pulse0				),
		.pulse1				( w_pulse1				),
		.pulse2				( w_pulse2				),
		.pulse3				( w_pulse3				),
		.pulse4				( w_pulse4				),
		.pulse5				( w_pulse5				),
		.pulse6				( w_pulse6				),
		.pulse7				( w_pulse7				)
	);

	// --------------------------------------------------------------------
	//	HDMI (v84+cdc: 4-slot lock-step CDC bridge clk85m -> dvi_rgb_clk)
	// --------------------------------------------------------------------
	wire [26:0] w_dvi_pack;
	trinity_dvi_video_cdc u_dvi_video_cdc (
		.wr_clk				( clk85m					),
		.wr_rst_n			( reset_n2					),
		.wr_data			( { w_video_hs, w_video_vs, w_video_de, w_video_r, w_video_g, w_video_b } ),
		.rd_clk				( dvi_rgb_clk				),
		.rd_rst_n			( dvi_reset_n				),
		.rd_data			( w_dvi_pack				)
	);

	DVI_TX_Top u_dvi (
		.I_rst_n			( dvi_reset_n				),		//input I_rst_n
		.I_serial_clk		( dvi_fclk				),		//input I_serial_clk (v76: gated HCLK)
		.I_rgb_clk			( dvi_rgb_clk			),		//input I_rgb_clk
		.I_rgb_vs			( w_dvi_pack[25]		),		//input I_rgb_vs
		.I_rgb_hs			( w_dvi_pack[26]		),		//input I_rgb_hs
		.I_rgb_de			( w_dvi_pack[24]		),		//input I_rgb_de
		.I_rgb_r			( w_dvi_pack[23:16]		),		//input [7:0] I_rgb_r
		.I_rgb_g			( w_dvi_pack[15:8]		),		//input [7:0] I_rgb_g
		.I_rgb_b			( w_dvi_pack[7:0]		),		//input [7:0] I_rgb_b
		.O_tmds_clk_p		( O_tmds_clk_p			),		//output O_tmds_clk_p
		.O_tmds_clk_n		( O_tmds_clk_n			),		//output O_tmds_clk_n
		.O_tmds_data_p		( O_tmds_data_p			),		//output [2:0] O_tmds_data_p
		.O_tmds_data_n		( O_tmds_data_n			)		//output [2:0] O_tmds_data_n
	);

	// --------------------------------------------------------------------
	//	SDRAM
	// --------------------------------------------------------------------
	trinity_sdram_burst #(
		.FREQ				( 85_500_000			)		//	Hz
	) u_sdram (
		.reset_n			( reset_n				),
		.clk				( clk85m				),		//	85.5MHz
		.clk_sdram			( clk85m_p				),
		.req_ready(backend_ready),.done(backend_done),.burst2(backend_burst2),
        .bus_wdata1(backend_data1),.bus_wdata_mask1(backend_mask1),.bus_rdata1(backend_rdata1),
        .sdram_init_busy	( w_sdram_init_busy		),
		.bus_address		( backend_word		),
		.bus_valid			( backend_valid			),
		.bus_write			( backend_write			),
		.bus_refresh		( backend_refresh		),
		.bus_wdata			( backend_data0			),
		.bus_wdata_mask		( backend_mask0	),
		.bus_rdata			( backend_rdata0			),
		.bus_rdata_en		( backend_rvalid		),
		.O_sdram_clk		( O_sdram_clk			),
		.O_sdram_cke		( O_sdram_cke			),
		.O_sdram_cs_n		( O_sdram_cs_n			),		// chip select
		.O_sdram_ras_n		( O_sdram_ras_n			),		// row address select
		.O_sdram_cas_n		( O_sdram_cas_n			),		// columns address select
		.O_sdram_wen_n		( O_sdram_wen_n			),		// write enable
		.IO_sdram_dq		( IO_sdram_dq			),		// 32 bit bidirectional data bus
		.O_sdram_addr		( O_sdram_addr			),		// 11 bit multiplexed address bus
		.O_sdram_ba			( O_sdram_ba			),		// two banks
		.O_sdram_dqm		( O_sdram_dqm			)		// data mask
	);

	// --------------------------------------------------------------------
	//	Debug p LED
	// --------------------------------------------------------------------
	ip_ws2812_led u_led (
		.reset_n			( reset_n				),
		.clk				( clk85m				),
		.wr					( w_wr					),
		.sending			( w_sending				),
		.red				( w_red					),
		.green				( w_green				),
		.blue				( w_blue				),
		.ws2812_led			( ws2812_led			)
	);

	// --------------------------------------------------------------------
	//	Debugger
	// --------------------------------------------------------------------
	ip_debugger u_debugger (
		.reset_n			( reset_n				),
		.clk				( clk85m				),
		.pulse0				( w_pulse0				),
		.pulse1				( w_pulse1				),
		.pulse2				( w_pulse2				),
		.pulse3				( w_pulse3				),
		.pulse4				( w_pulse4				),
		.pulse5				( w_pulse5				),
		.pulse6				( w_pulse6				),
		.pulse7				( w_pulse7				),
		.wr					( w_wr					),
		.sending			( w_sending				),
		.red				( w_red					),
		.green				( w_green				),
		.blue				( w_blue				)
	);
endmodule
