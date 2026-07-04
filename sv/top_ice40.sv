`default_nettype none
`timescale 1ns / 1ps

module top_ice40 (
    input  wire logic clk_12m,      // 12 MHz clock
    input  wire logic btn_rst_n,    // reset button

    input  wire logic lcd_clk,
    input  wire logic lcd_cs_n,
    input  wire logic lcd_d_cx,
    input  wire logic lcd_mosi,
    //output      logic lcd_miso,

    output      logic led_red,
    output      logic led_grn,

    output      logic dvi_clk,      // DVI pixel clock
    output      logic dvi_hsync,    // DVI horizontal sync
    output      logic dvi_vsync,    // DVI vertical sync
    output      logic dvi_de,       // DVI data enable
    output      logic [3:0] dvi_r,  // 4-bit DVI red
    output      logic [3:0] dvi_g,  // 4-bit DVI green
    output      logic [3:0] dvi_b   // 4-bit DVI blue
);

    logic clk_sys, clk_sys_2x;
    logic rst_sys;

    logic pll_locked;

    // The SB_PLL40_CORE primitive should be used when the source clock of the PLL is driven by FPGA
    // routing i.e. when the PLL source clock originates on the FPGA or is driven by an input pad that is not in
    // the bottom IO bank (IO Bank 2).

    // The SB_PLL40_PAD primitive should be used when the source clock of the PLL is driven by an input pad
    // that is located in the bottom IO bank (IO Bank 2) or the top IO bank (IO Bank 0), and the source clock is
    // not required inside the FPGA.

    // The SB_PLL40_2_PAD primitive should be used when the source clock of the PLL is driven by an input
    // pad that is located in the bottom IO bank (IO Bank 2) or the top IO bank (IO Bank 0), and in addition to
    // the PLL output, the source clock is also required inside the FPGA.

    // The SB_PLL40_2F_CORE primitive should be used when PLL is used to generate 2 different output
    // frequencies, and the source clock of the PLL is driven by FPGA routing i.e. when the PLL source clock
    // originates on the FPGA.

    // The SB_PLL40_2F_PAD primitive should be used when the PLL is used to generate 2 different output
    // frequencies, and the source clock of the PLL is driven by an input pad located in the bottom IO bank (IO
    // Bank 2) or the top IO bank (IO Bank 0).

    // PLL = 804.000 MHz
    // OUT =  25.125 MHz

    SB_PLL40_PAD #(
        .DIVR(4'b0000),
        .DIVF(7'b1000010),
        .DIVQ(3'b101),
        .FILTER_RANGE(3'b001),
        .FEEDBACK_PATH("SIMPLE"),
		.DELAY_ADJUSTMENT_MODE_FEEDBACK("FIXED"),
		.FDA_FEEDBACK(4'b0000),
		// .SHIFTREG_DIV_MODE(2'b00),
		.PLLOUT_SELECT("GENCLK"),
		// .PLLOUT_SELECT_PORTA("GENCLK"),
		// .PLLOUT_SELECT_PORTB("GENCLK"),
		// .ENABLE_ICEGATE_PORTA(1'b0),
		// .ENABLE_ICEGATE_PORTB(1'b0)
    ) SB_PLL40_PAD_inst (
        .PACKAGEPIN(clk_12m),
        .PLLOUTCORE(),
        // .PLLOUTCOREA(),
        .PLLOUTGLOBAL(clk_sys),
        // .PLLOUTGLOBALA(clk_sys_2x),
        // .PLLOUTCOREB(),
        // .PLLOUTGLOBALB(clk_sys),
        // // .PLLOUTGLOBAL(clk_sys),  // use global clock network
        .EXTFEEDBACK(1'b0),
        .DYNAMICDELAY(8'h00),
        .RESETB(btn_rst_n),
        .BYPASS(1'b0),
        // .LATCHINPUTVALUE(1'b0),
        .LOCK(pll_locked)
        // .SDI(1'b0),
        // .SDO(),
        // .SCLK(1'b0)
    );

    logic pll_locked_sync_0;
    logic clk_sys_pll_locked;
    always_ff @(posedge clk_sys) begin
        pll_locked_sync_0 <= pll_locked;
        clk_sys_pll_locked <= pll_locked_sync_0;
    end

    always_ff @(posedge clk_sys) rst_sys <= !clk_sys_pll_locked;

    // logic       lcd_clk_buf;
    // logic       lcd_d_cx_q;
    // logic       lcd_mosi_q;

    logic       fb_clk;
    logic       fb_hsync;
    logic       fb_vsync;
    logic       fb_de;
    logic [3:0] fb_r, fb_g, fb_b;

    top top_inst (
        .clk(clk_sys),
        .rst(rst_sys),

        .lcd_clk(lcd_clk),
        .lcd_cs_n(lcd_cs_n),
        .lcd_d_cx(lcd_d_cx),
        .lcd_mosi(lcd_mosi),

        .led_red(led_red),
        .led_grn(led_grn),

        .fb_clk(fb_clk),
        .fb_hsync(fb_hsync),
        .fb_vsync(fb_vsync),
        .fb_de(fb_de),
        .fb_r(fb_r),
        .fb_g(fb_g),
        .fb_b(fb_b)
    );

// `ifdef SB_IO
//     SB_GB_IO #(
//         .PIN_TYPE(6'b000001), // PIN_INPUT_SIMPLE
//         .PULLUP(1'b0),
//         .IO_STANDARD("SB_LVCMOS")
//     ) lcd_clk_io (
//         .PACKAGE_PIN(lcd_clk),
//         .GLOBAL_BUFFER_OUTPUT(lcd_clk_buf)
//     );

//     SB_IO #(
//         .PIN_TYPE(6'b000000), // PIN_INPUT_REGISTERED
//         .PULLUP(1'b0),
//         .NEG_TRIGGER(1'b0),
//         .IO_STANDARD("SB_LVCMOS")
//     ) lcd_d_cx_io (
//         .PACKAGE_PIN(lcd_d_cx),
//         .INPUT_CLK(lcd_clk_buf),
//         .D_IN_0(lcd_d_cx_q)
//     );

//     SB_IO #(
//         .PIN_TYPE(6'b000000), // PIN_INPUT_REGISTERED
//         .PULLUP(1'b0),
//         .NEG_TRIGGER(1'b0),
//         .IO_STANDARD("SB_LVCMOS")
//     ) lcd_mosi_io (
//         .PACKAGE_PIN(lcd_mosi),
//         .INPUT_CLK(lcd_clk_buf),
//         .D_IN_0(lcd_mosi_q)
//     );
// `else
    // assign lcd_clk_buf = lcd_clk;

    // always_ff @(posedge lcd_clk) begin
    //     lcd_d_cx_q <= lcd_d_cx;
    //     lcd_mosi_q <= lcd_mosi;
    // end
// `endif

    SB_IO #(
        .PIN_TYPE(6'b010100)  // PIN_OUTPUT_REGISTERED
    ) dvi_signal_io [14:0] (
        .PACKAGE_PIN({dvi_hsync, dvi_vsync, dvi_de, dvi_r, dvi_g, dvi_b}),
        .OUTPUT_CLK(fb_clk),
        .D_OUT_0({fb_hsync, fb_vsync, fb_de, fb_r, fb_g, fb_b}),
        .D_OUT_1()
    );

    SB_IO #(
        .PIN_TYPE(6'b010000)  // PIN_OUTPUT_DDR
    ) dvi_clk_io (
        .PACKAGE_PIN(dvi_clk),
        .OUTPUT_CLK(fb_clk),
        .D_OUT_0(1'b0),
        .D_OUT_1(1'b1)
    );
endmodule
