`default_nettype none
`timescale 1ns / 1ps

module fb (
    input  wire logic clk_sys,
    input  wire logic rst_sys,

    output      logic       pixel_wr_rdy,
    input  wire logic [9:0] pixel_wr_x,
    input  wire logic [9:0] pixel_wr_y,
    input  wire logic [3:0] pixel_wr_r,
    input  wire logic [3:0] pixel_wr_g,
    input  wire logic [3:0] pixel_wr_b,
    input  wire logic       pixel_wr_stb,

    input  wire logic clk_pix,
    input  wire logic rst_pix,

    output      logic       hsync_o,
    output      logic       vsync_o,
    output      logic       de_o,
    output      logic [3:0] r_o,
    output      logic [3:0] g_o,
    output      logic [3:0] b_o
);

    // display sync signals and coordinates
    localparam CORDW = 11;  // signed coordinate width (bits)
    logic signed [CORDW-1:0] sx, sy;
    logic hsync, vsync;
    logic de;
    logic frame, line;
    display_480p #(.CORDW(CORDW)) display_inst (
        .clk_pix,
        .rst_pix,
        .sx,
        .sy,
        .hsync,
        .vsync,
        .de,
        .frame,
        .line
    );

    logic [3:1] hsync_q;
    logic [3:1] vsync_q;
    logic [3:1] de_q;

    always_ff @(posedge clk_pix) begin
        hsync_q <= { hsync_q[2], hsync_q[1], hsync };
        vsync_q <= { vsync_q[2], vsync_q[1], vsync };
        de_q    <= {    de_q[2]   , de_q[1],    de };
    end

    localparam FB_SCALE_X = 2;
    localparam FB_SCALE_Y = 2;
    localparam FB_PIX_PER_ADDR = 5;
    localparam FB_ADDR_STRIDE = 320 / FB_PIX_PER_ADDR;
    localparam FB_ADDRW  = 14;

    logic [FB_ADDRW-1:0] fb_addr_write;
    logic [FB_ADDRW-1:0] fb_addr_read = 0;

    logic fb_read_en = 0;
    logic fb_write_arm = 0;

    logic [FB_ADDRW-1:0] fb_y;

    logic [$clog2(FB_SCALE_X):0] x_div = 0;
    logic [$clog2(FB_SCALE_Y):0] y_div = 0;

    logic [$clog2(FB_PIX_PER_ADDR):0] pix_div;
    logic [$clog2(FB_PIX_PER_ADDR):0] pix_div_q1;
    logic [$clog2(FB_PIX_PER_ADDR):0] pix_div_q2;

    wire x_div_wrap   = (  x_div == (FB_SCALE_X     -1));
    wire y_div_wrap   = (  y_div == (FB_SCALE_Y     -1));
    wire pix_div_wrap = (pix_div == (FB_PIX_PER_ADDR-1));

    always_ff @(posedge clk_sys) begin
        if (rst_sys) begin
            x_div <= 0;

            y_div <= 0;

            pix_div_q1 <= 0;
            pix_div_q2 <= 0;
            pix_div <= 0;

            fb_y <= 0;

            fb_read_en <= 0;
            fb_write_arm <= 0;

            fb_addr_read <= 0;
        end else begin
            if (line) begin
                if (sy == 0) begin
                    y_div <= 0;
                    fb_y <= 0;
                end else begin
                    if (y_div_wrap) begin
                        y_div <= 0;
                        fb_y <= fb_y + FB_ADDR_STRIDE;
                    end else begin
                        y_div <= y_div + 1;
                    end
                end
            end

            fb_read_en <= 0;
            fb_write_arm <= 1;

            pix_div_q1 <= pix_div;
            pix_div_q2 <= pix_div_q1;

            if (de) begin
                if (!de_q[1]) begin
                    x_div <= 0;
                    pix_div <= 0;
                    fb_read_en <= 1;
                    fb_write_arm <= 0;
                    fb_addr_read <= fb_y;
                end else begin
                    x_div <= x_div + 1;
                    if (x_div_wrap) begin
                        x_div <= 0;
                        pix_div <= pix_div + 1;
                        if (pix_div_wrap) begin
                            pix_div <= 0;
                            fb_read_en <= 1;
                            fb_write_arm <= 0;
                            fb_addr_read <= fb_addr_read + 1;
                        end
                    end
                end
            end
        end
    end

    // logic pixel_wr_en_q1;
    // always_ff @(posedge clk_sys) begin
    //     pixel_wr_en_q1 <= pixel_wr_en;
    // end

    logic [FB_ADDRW-1:0] fb_wr_addr;
    logic [$clog2(FB_PIX_PER_ADDR):0] fb_wr_subaddr;
    logic fb_wr_stb;
    logic fb_wr_valid;

    fb_addr #(
        .PIX_PER_ADDR(FB_PIX_PER_ADDR),
        .XY_WIDTH(10),
        .Y_ADDR_STRIDE(FB_ADDR_STRIDE),
        .ADDR_WIDTH(FB_ADDRW)
    ) fb_addr_inst (
        .clk(clk_sys),
        .rst(rst_sys),

        .in_rdy(pixel_wr_rdy),
        .in_x(pixel_wr_x),
        .in_y(pixel_wr_y),
        .in_stb(pixel_wr_stb),

        .out_addr(fb_wr_addr),
        .out_subaddr(fb_wr_subaddr),
        .out_stb(fb_wr_stb),
        .out_valid(fb_wr_valid)
    );

    logic [63:0] fb_colr_write;
    logic [15:0] fb_colr_write_nibble_en;
    logic        fb_colr_write_en;

    assign fb_colr_write = { 4'b0000,
        pixel_wr_r, pixel_wr_g, pixel_wr_b,
        pixel_wr_r, pixel_wr_g, pixel_wr_b,
        pixel_wr_r, pixel_wr_g, pixel_wr_b,
        pixel_wr_r, pixel_wr_g, pixel_wr_b,
        pixel_wr_r, pixel_wr_g, pixel_wr_b
    };

    always_comb begin
        case (fb_wr_subaddr)
            0: fb_colr_write_nibble_en = 16'b1000_0000_0000_0111;
            1: fb_colr_write_nibble_en = 16'b1000_0000_0011_1000;
            2: fb_colr_write_nibble_en = 16'b1000_0001_1100_0000;
            3: fb_colr_write_nibble_en = 16'b1000_1110_0000_0000;
            4: fb_colr_write_nibble_en = 16'b1111_0000_0000_0000;
            default: fb_colr_write_nibble_en = 16'b1000_0000_0000_0000;
        endcase
    end

    assign fb_addr_write = fb_wr_addr;

    logic fb_colr_write_available;

    always_ff @(posedge clk_sys) begin
        if (rst_sys)
            fb_colr_write_available <= 0;
        else
            if (fb_wr_stb)
                fb_colr_write_available <= 1;
            else if (fb_write_arm)
                fb_colr_write_available <= 0;
    end

    assign fb_colr_write_en = fb_colr_write_available && fb_write_arm;

    logic [2:1] fb_read_en_q;
    logic [63:0] fb_colr_read;
    logic [63:0] fb_colr_read_q = 0;

    always_ff @(posedge clk_sys) begin
        fb_read_en_q <= { fb_read_en_q[1], fb_read_en };

        if (fb_read_en_q[1]) begin
            fb_colr_read_q <= fb_colr_read;
        end
    end

    wire [FB_ADDRW-1:0] fb_addr = fb_colr_write_en ? fb_addr_write : fb_addr_read;

    SB_SPRAM256KA spram_inst0 (
        .ADDRESS(fb_addr),
        .DATAIN(fb_colr_write[15:0]),
        .MASKWREN(fb_colr_write_nibble_en[3:0]),
        .WREN(fb_colr_write_en),
        .CHIPSELECT(1'b1),
        .CLOCK(clk_sys),
        .STANDBY(1'b0),
        .SLEEP(1'b0),
        .POWEROFF(1'b1),
        .DATAOUT(fb_colr_read[15:0])
    );

    SB_SPRAM256KA spram_inst1 (
        .ADDRESS(fb_addr),
        .DATAIN(fb_colr_write[31:16]),
        .MASKWREN(fb_colr_write_nibble_en[7:4]),
        .WREN(fb_colr_write_en),
        .CHIPSELECT(1'b1),
        .CLOCK(clk_sys),
        .STANDBY(1'b0),
        .SLEEP(1'b0),
        .POWEROFF(1'b1),
        .DATAOUT(fb_colr_read[31:16])
    );

    SB_SPRAM256KA spram_inst2 (
        .ADDRESS(fb_addr),
        .DATAIN(fb_colr_write[47:32]),
        .MASKWREN(fb_colr_write_nibble_en[11:8]),
        .WREN(fb_colr_write_en),
        .CHIPSELECT(1'b1),
        .CLOCK(clk_sys),
        .STANDBY(1'b0),
        .SLEEP(1'b0),
        .POWEROFF(1'b1),
        .DATAOUT(fb_colr_read[47:32])
    );

    SB_SPRAM256KA spram_inst3 (
        .ADDRESS(fb_addr),
        .DATAIN(fb_colr_write[63:48]),
        .MASKWREN(fb_colr_write_nibble_en[15:12]),
        .WREN(fb_colr_write_en),
        .CHIPSELECT(1'b1),
        .CLOCK(clk_sys),
        .STANDBY(1'b0),
        .SLEEP(1'b0),
        .POWEROFF(1'b1),
        .DATAOUT(fb_colr_read[63:48])
    );

    wire [11:0] fb_color_read_pix = fb_colr_read_q[(12*pix_div_q2)+:12];

    wire [3:0] paint_r = fb_color_read_pix[11: 8];
    wire [3:0] paint_g = fb_color_read_pix[ 7: 4];
    wire [3:0] paint_b = fb_color_read_pix[ 3: 0];

    always_ff @(posedge clk_pix) begin
        if (de_q[3]) begin
            r_o <= paint_r;
            g_o <= paint_g;
            b_o <= paint_b;
        end else begin
            r_o <= 0;
            g_o <= 0;
            b_o <= 0;
        end

        hsync_o <= hsync_q[3];
        vsync_o <= vsync_q[3];
        de_o <= de_q[3];
    end

endmodule
