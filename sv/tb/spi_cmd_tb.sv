`default_nettype none
`timescale 1ns / 1ps

module spi_cmd_tb();
    parameter SPI_CLK_PERIOD = 50.137031;    // 20.00-ish MHz
    parameter SYS_CLK_PERIOD = 39.777247;    // 25.14 MHz

    logic sys_clk;
    logic sys_rst;

    ///////////////////////////////////////////////////////////////////

    logic spi_cs_n;
    logic spi_clk;
    logic spi_mosi;
    // logic spi_miso;

    logic d_cx;

    logic [7:0] lcd_out_data;
    logic       lcd_out_d_cx;
    logic       lcd_out_stb;

    spi_peripheral dut_spi (
        .spi_cs_n(spi_cs_n),
        .spi_clk(spi_clk),
        .spi_mosi(spi_mosi),
        // .spi_miso(spi_miso),
        .spi_d_cx(d_cx),

        .sys_clk(sys_clk),
        .sys_rst(sys_rst),

        .sys_out_data(lcd_out_data),
        .sys_out_d_cx(lcd_out_d_cx),
        .sys_out_stb(lcd_out_stb)
    );

    ///////////////////////////////////////////////////////////////////

    logic [15:0] pixel_column;
    logic [15:0] pixel_page;
    logic [7:0] pixel_r;
    logic [7:0] pixel_g;
    logic [7:0] pixel_b;
    logic       pixel_stb;

    cmd dut_cmd (
        .clk(sys_clk),
        .rst(sys_rst),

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

    ///////////////////////////////////////////////////////////////////

    // typedef struct packed {
    //     logic [9:0] column;
    //     logic [9:0] page;
    //     logic [3:0] r;
    //     logic [3:0] g;
    //     logic [3:0] b;
    // } pixel_fifo_record_t;

    parameter PIXEL_FIFO_DEPTH = 256;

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

    // assign led_red = !pixel_fifo_full;
    // assign led_grn = !pixel_fifo_empty;

    wire pixel_fifo_clk = sys_clk;

    // SB_RAM256x16 pixel_ram_l (
    SB_RAM40_4K #(
        .WRITE_MODE(0),
        .READ_MODE(0)
    ) pixel_ram_l (
        .RDATA(pixel_fifo_rd_data[15:0]),
        .RADDR(pixel_fifo_rd_addr),
        .RCLK(pixel_fifo_clk),
        .RCLKE(1'b1),
        .RE(pixel_fifo_rd_re),
        .WADDR(pixel_fifo_wr_addr),
        .WCLK(pixel_fifo_clk),
        .WCLKE(1'b1),
        .WDATA(pixel_fifo_wr_data[15:0]),
        .WE(pixel_fifo_wr_we),
        .MASK(16'b0)
    );

    // SB_RAM256x16 pixel_ram_h (
    SB_RAM40_4K #(
        .WRITE_MODE(0),
        .READ_MODE(0)
    ) pixel_ram_h (
        .RDATA(pixel_fifo_rd_data[31:16]),
        .RADDR(pixel_fifo_rd_addr),
        .RCLK(pixel_fifo_clk),
        .RCLKE(1'b1),
        .RE(pixel_fifo_rd_re),
        .WADDR(pixel_fifo_wr_addr),
        .WCLK(pixel_fifo_clk),
        .WCLKE(1'b1),
        .WDATA(pixel_fifo_wr_data[31:16]),
        .WE(pixel_fifo_wr_we),
        .MASK(16'b0)
    );

    always_ff @(posedge pixel_fifo_clk) begin
        if (sys_rst) begin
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

    // assign pixel_fifo_wr_data.column = pixel_column[9:0];
    // assign pixel_fifo_wr_data.page   = pixel_page[9:0];
    // assign pixel_fifo_wr_data.r      = pixel_r[7:4];
    // assign pixel_fifo_wr_data.g      = pixel_g[7:4];
    // assign pixel_fifo_wr_data.b      = pixel_b[7:4];
    assign pixel_fifo_wr_data = { pixel_column[9:0], pixel_page[9:0], pixel_r[7:4], pixel_g[7:4], pixel_b[7:4] };

    assign pixel_fifo_wr_en = pixel_stb;

assign pixel_fifo_rd_en = 1;

    ///////////////////////////////////////////////////////////////////

    always #(SPI_CLK_PERIOD / 2) spi_clk = ~spi_clk;

    always #(SYS_CLK_PERIOD / 2) sys_clk = ~sys_clk;

    initial begin
        $dumpfile("out/spi_cmd_tb.lxt");
        $dumpvars(0, spi_cmd_tb);
    end

    integer i;
    integer f_in_handle, f_in_result;

    logic       f_in_d_cx = 1;
    logic       f_in_d_cx_last = 1;
    logic [7:0] f_in_data_in;

    initial begin
        sys_clk <= 1;

        spi_clk <= 0;
        spi_cs_n <= 1;
        spi_mosi <= 0;
        d_cx <= 1;

        #100 sys_rst <= 1;

        #100 sys_rst <= 0;

        f_in_handle = $fopen("tb/spi_peripheral_input_short.csv", "r");
        while (1) begin
            f_in_d_cx_last = f_in_d_cx;
            f_in_result = $fscanf(f_in_handle, "%h,%h", f_in_d_cx, f_in_data_in);

            if (f_in_result == 0) begin
                break;
            end

            if (f_in_d_cx == 0) begin
                if (f_in_d_cx_last == 1) begin
                    spi_clk <= 0;
                    #486;
                    spi_cs_n <= 1;
                    #288;
                end

                d_cx <= f_in_d_cx;
                #940;
                spi_cs_n <= 0;
                #1156;

                for (int i=0; i<8; i++) begin
                    spi_clk <= 0;
                    spi_mosi <= f_in_data_in[7 - i];
                    #25;
                    spi_clk <= 1;
                    #25;
                end

                spi_clk <= 0;
                #486;
                spi_cs_n <= 1;
                #288;
                d_cx <= 1;
                #1492;
            end else begin
                if (f_in_d_cx_last == 0) begin
                    spi_cs_n <= 0;
                    #1156;
                end

                for (int i=0; i<8; i++) begin
                    spi_clk <= 0;
                    spi_mosi <= f_in_data_in[7 - i];
                    #25;
                    spi_clk <= 1;
                    #25;
                end
            end
        end

        #1000 $finish;
    end
endmodule
