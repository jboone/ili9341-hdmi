`default_nettype none
`timescale 1ns / 1ps

module top (
    input  wire logic clk,
    input  wire logic rst,

    input  wire logic lcd_clk,
    input  wire logic lcd_cs_n,
    input  wire logic lcd_d_cx,
    input  wire logic lcd_mosi,
    //output      logic lcd_miso,

    output      logic led_red,
    output      logic led_grn,

    output      logic fb_clk,
    output      logic fb_hsync,    // DVI horizontal sync
    output      logic fb_vsync,    // DVI vertical sync
    output      logic fb_de,       // DVI data enable
    output      logic [3:0] fb_r,  // 4-bit DVI red
    output      logic [3:0] fb_g,  // 4-bit DVI green
    output      logic [3:0] fb_b   // 4-bit DVI blue
);
    // system clock is the same as pixel clock on iCE40
    wire clk_sys = clk;
    wire rst_sys = rst;

    wire clk_pix = clk;
    wire rst_pix = rst;

    logic [7:0] lcd_out_data;
    logic       lcd_out_d_cx;
    logic       lcd_out_stb;

    spi_peripheral lcd_inst (
        .spi_cs_n(lcd_cs_n),
        .spi_clk(lcd_clk),
        // .spi_mosi_q(lcd_mosi_q),
        .spi_mosi(lcd_mosi),
        // .spi_miso(lcd_miso),
        // .spi_d_cx_q(lcd_d_cx_q),
        .spi_d_cx(lcd_d_cx),

        .sys_clk(clk_sys),
        .sys_rst(rst_sys),

        .sys_out_data(lcd_out_data),
        .sys_out_d_cx(lcd_out_d_cx),
        .sys_out_stb(lcd_out_stb)
    );

    logic [15:0] pixel_column;
    logic [15:0] pixel_page;
    logic [7:0] pixel_r;
    logic [7:0] pixel_g;
    logic [7:0] pixel_b;
    logic       pixel_stb;

    cmd cmd_inst (
        .clk(clk_sys),
        .rst(rst_sys),

        .data_cmd_n(lcd_out_d_cx),
        .data_in_stb(lcd_out_stb),
        .data_in(lcd_out_data),

        .pixel_column(pixel_column),
        .pixel_page(pixel_page),
        .pixel_r(pixel_r),
        .pixel_g(pixel_g),
        .pixel_b(pixel_b),
        .pixel_stb(pixel_stb)
    );

    parameter PIXEL_FIFO_DEPTH = 16;

    // pixel_fifo_record_t pixel_fifo_wr_data;
    logic [31:0] pixel_fifo_wr_data;
    logic [ 7:0] pixel_fifo_wr_addr;
    logic        pixel_fifo_wr_en;

    // pixel_fifo_record_t pixel_fifo_rd_data;
    logic [31:0] pixel_fifo_rd_data;
    logic [ 7:0] pixel_fifo_rd_addr;
    logic        pixel_fifo_rd_en;

    logic [ 8:0] pixel_fifo_count;
    logic        pixel_fifo_full;
    logic        pixel_fifo_empty;

    // pixel_fifo_record_t pixel_fifo_mem [0:PIXEL_FIFO_DEPTH - 1];
    // logic [31:0] pixel_fifo_mem [0:PIXEL_FIFO_DEPTH - 1];

    assign pixel_fifo_full = (pixel_fifo_count == PIXEL_FIFO_DEPTH);
    assign pixel_fifo_empty = (pixel_fifo_count == 0);
    // assign pixel_fifo_rd_data = pixel_fifo_mem[pixel_fifo_rd_addr];

    wire pixel_fifo_wr_we = pixel_fifo_wr_en && !pixel_fifo_full;
    wire pixel_fifo_rd_re = pixel_fifo_rd_en && !pixel_fifo_empty;

    assign led_red = 1'b1; //!pixel_fifo_full;
    assign led_grn = 1'b0; //!pixel_fifo_empty;

    // SB_RAM256x16 pixel_ram_l (
    SB_RAM40_4K #(
        .WRITE_MODE(0),
        .READ_MODE(0)
    ) pixel_ram_l (
        .WADDR(11'(pixel_fifo_wr_addr)),
        .WDATA(pixel_fifo_wr_data[15:0]),
        .WE(pixel_fifo_wr_we),
        .MASK(16'b0),
        .WCLK(clk_sys),
        .WCLKE(1'b1),

        .RADDR(11'(pixel_fifo_rd_addr)),
        .RDATA(pixel_fifo_rd_data[15:0]),
        .RE(pixel_fifo_rd_re),
        .RCLK(clk_sys),
        .RCLKE(1'b1)
    );

    // SB_RAM256x16 pixel_ram_h (
    SB_RAM40_4K #(
        .WRITE_MODE(0),
        .READ_MODE(0)
    ) pixel_ram_h (
        .WADDR(11'(pixel_fifo_wr_addr)),
        .WDATA(pixel_fifo_wr_data[31:16]),
        .WE(pixel_fifo_wr_we),
        .MASK(16'b0),
        .WCLK(clk_sys),
        .WCLKE(1'b1),

        .RADDR(11'(pixel_fifo_rd_addr)),
        .RDATA(pixel_fifo_rd_data[31:16]),
        .RE(pixel_fifo_rd_re),
        .RCLK(clk_sys),
        .RCLKE(1'b1)
    );

    always_ff @(posedge clk_sys) begin
        if (rst_sys) begin
            pixel_fifo_wr_addr <= 0;
            pixel_fifo_rd_addr <= 0;
            pixel_fifo_count <= 0;
        end else begin
            if (pixel_fifo_wr_en && !pixel_fifo_full) begin
                // pixel_fifo_mem[pixel_fifo_wr_addr] <= pixel_fifo_wr_data;
                pixel_fifo_wr_addr <= (pixel_fifo_wr_addr == PIXEL_FIFO_DEPTH - 1) ? 0 : pixel_fifo_wr_addr + 1;
                pixel_fifo_count <= pixel_fifo_count + 1;
            end
            if (pixel_fifo_rd_en && !pixel_fifo_empty) begin
                // pixel_fifo_rd_data <= pixel_fifo_mem[pixel_fifo_rd_addr];
                pixel_fifo_rd_addr <= (pixel_fifo_rd_addr == PIXEL_FIFO_DEPTH - 1) ? 0 : pixel_fifo_rd_addr + 1;
                pixel_fifo_count <= pixel_fifo_count - 1;
            end
        end
    end

    assign pixel_fifo_wr_data = { pixel_column[9:0], pixel_page[9:0], pixel_r[7:4], pixel_g[7:4], pixel_b[7:4] };

    assign pixel_fifo_wr_en = pixel_stb;

    logic       pixel_wr_rdy;
    logic [9:0] pixel_wr_x;
    logic [9:0] pixel_wr_y;
    logic [3:0] pixel_wr_r;
    logic [3:0] pixel_wr_g;
    logic [3:0] pixel_wr_b;
    logic       pixel_wr_stb;

    assign pixel_wr_x = pixel_fifo_rd_data[31:22];
    assign pixel_wr_y = pixel_fifo_rd_data[21:12];
    assign pixel_wr_r = pixel_fifo_rd_data[11: 8];
    assign pixel_wr_g = pixel_fifo_rd_data[ 7: 4];
    assign pixel_wr_b = pixel_fifo_rd_data[ 3: 0];

    assign pixel_fifo_rd_en = pixel_wr_rdy && !pixel_fifo_empty;

    always_ff @(posedge clk_sys) begin
        pixel_wr_stb <= pixel_fifo_rd_en;
    end


    // logic       fb_hsync;
    // logic       fb_vsync;
    // logic       fb_de;
    // logic [3:0] fb_r, fb_g, fb_b;

    fb fb_inst (
        .clk_sys(clk_sys),
        .rst_sys(rst_sys),

        .pixel_wr_rdy(pixel_wr_rdy),
        .pixel_wr_x(pixel_wr_x),
        .pixel_wr_y(pixel_wr_y),
        .pixel_wr_r(pixel_wr_r),
        .pixel_wr_g(pixel_wr_g),
        .pixel_wr_b(pixel_wr_b),
        .pixel_wr_stb(pixel_wr_stb),

        .clk_pix(clk_pix),
        .rst_pix(rst_pix),

        .hsync_o(fb_hsync),
        .vsync_o(fb_vsync),
        .de_o(fb_de),
        .r_o(fb_r),
        .g_o(fb_g),
        .b_o(fb_b)
    );

    assign fb_clk = clk_pix;

endmodule
