`default_nettype none
`timescale 1ns / 1ps

module fb_tb();
    parameter CLK_PIX_PERIOD = 39.777247;   // 25.14 MHz

    integer i;
    integer f_in_handle, f_in_result;

    logic clk_pix;
    logic rst_pix;

    always #(CLK_PIX_PERIOD / 2) clk_pix = ~clk_pix;

    wire clk_sys = clk_pix;
    wire rst_sys = rst_pix;

    logic       pixel_wr_rdy;
    logic [9:0] pixel_wr_x;
    logic [9:0] pixel_wr_y;
    logic [3:0] pixel_wr_r;
    logic [3:0] pixel_wr_g;
    logic [3:0] pixel_wr_b;
    logic       pixel_wr_en;

    logic       hsync_o;
    logic       vsync_o;
    logic       de_o;
    logic [3:0] r_o;
    logic [3:0] g_o;
    logic [3:0] b_o;

    fb dut (
        .clk_sys(clk_sys),
        .rst_sys(rst_sys),

        .pixel_wr_rdy(pixel_wr_rdy),
        .pixel_wr_x(pixel_wr_x),
        .pixel_wr_y(pixel_wr_y),
        .pixel_wr_r(pixel_wr_r),
        .pixel_wr_g(pixel_wr_g),
        .pixel_wr_b(pixel_wr_b),
        .pixel_wr_en(pixel_wr_en),

        .clk_pix(clk_pix),
        .rst_pix(rst_pix),

        .hsync_o(hsync_o),
        .vsync_o(vsync_o),
        .de_o(de_o),
        .r_o(r_o),
        .g_o(g_o),
        .b_o(b_o)
    );

    initial begin
        $dumpfile("fb_tb.lxt");
        $dumpvars(0, fb_tb);
    end

    initial begin
        clk_pix = 1;
        rst_pix = 1;

        #100 rst_pix = 0;

        #19_000_000 $finish;
    end

    logic       f_in_pixel_wr_en = 0;
    logic [9:0] f_in_pixel_wr_x = 0;
    logic [9:0] f_in_pixel_wr_y = 0;
    logic [7:0] f_in_pixel_wr_r = 0;
    logic [7:0] f_in_pixel_wr_g = 0;
    logic [7:0] f_in_pixel_wr_b = 0;

    initial begin
        pixel_wr_en <= 0;
        pixel_wr_x <= 0;
        pixel_wr_y <= 0;
        pixel_wr_r <= 0;
        pixel_wr_g <= 0;
        pixel_wr_b <= 0;

        // @(negedge rst_pix);

        #1438400;

        @(posedge clk_pix);

        f_in_handle = $fopen("fb_input.csv", "r");
        while (1) begin
            if (pixel_wr_rdy) begin
                f_in_result = $fscanf(f_in_handle, "%d,%d,%d,%h,%h,%h", f_in_pixel_wr_en, f_in_pixel_wr_x, f_in_pixel_wr_y, f_in_pixel_wr_r, f_in_pixel_wr_g, f_in_pixel_wr_b);
                if (f_in_result <= 0) begin
                    break;
                end

                i = i + 1;

                pixel_wr_en <= f_in_pixel_wr_en;
                pixel_wr_x  <= f_in_pixel_wr_x;
                pixel_wr_y  <= f_in_pixel_wr_y;
                pixel_wr_r  <= f_in_pixel_wr_r;
                pixel_wr_g  <= f_in_pixel_wr_g;
                pixel_wr_b  <= f_in_pixel_wr_b;
            end

            @(posedge clk_sys);

            pixel_wr_en <= 0;

            @(posedge clk_sys);
        end
    end

endmodule
