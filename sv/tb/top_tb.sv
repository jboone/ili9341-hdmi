`default_nettype none
`timescale 1ns / 1ps

module top_tb();
    // parameter SPI_CLK_PERIOD = 50.137031;   // 20.00-ish MHz
    parameter CLK_PIX_PERIOD = 39.777247;   // 25.14 MHz

    logic clk;
    logic rst;

    logic spi_cs_n;
    logic spi_clk;
    logic spi_mosi;
    // logic spi_miso;

    logic d_cx;

    logic spi_mosi_q;
    logic d_cx_q;

    always_ff @(posedge spi_clk) begin
        spi_mosi_q <= #15 spi_mosi;
        d_cx_q <= #15 d_cx;
    end


    // always #(SPI_CLK_PERIOD / 2) spi_clk = ~spi_clk;
    always #(CLK_PIX_PERIOD / 2) clk = ~clk;

    top dut (
        .clk(clk),
        .rst(rst),

        .lcd_clk(spi_clk),
        .lcd_cs_n(spi_cs_n),
        .lcd_d_cx_q(d_cx_q),
        .lcd_mosi_q(spi_mosi_q)
    );

    ///////////////////////////////////////////////////////////////////

    initial begin
        $dumpfile("out/top_tb.lxt");
        $dumpvars(0, top_tb);
    end

    integer i;
    integer f_in_handle, f_in_result;

    logic       f_in_d_cx = 1;
    logic       f_in_d_cx_last = 1;
    logic [7:0] f_in_data_in;

    initial begin
        clk <= 1;
        rst <= 0;

        spi_clk <= 0;
        spi_cs_n <= 1;
        spi_mosi <= 1'bz;
        d_cx <= 1;

        #100 rst <= 1;

        #500 rst <= 0;

        f_in_handle = $fopen("tb/spi_peripheral_input_short.csv", "r");
        while (1) begin
            f_in_d_cx_last = f_in_d_cx;
            f_in_result = $fscanf(f_in_handle, "%h,%h", f_in_d_cx, f_in_data_in);

            if (f_in_result == 0) begin
                break;
            end

            // Send a byte of data.

            // Is it a new transaction?

            if (f_in_d_cx != f_in_d_cx_last) begin
                // It's a new transaction.

                // End the last transaction.
                spi_mosi <= 1'bz;
                #486;

                spi_cs_n <= 1;
                #288;

                // Send D_CX before asserting CS#
                d_cx <= f_in_d_cx;
                #940;

                // Assert CS#
                spi_cs_n <= 0;

                // Send first bit of transaction along with CS#
                spi_mosi <= f_in_data_in[7];

                #1156;
            end

            for (int i=0; i<8; i++) begin
                spi_mosi <= f_in_data_in[7 - i];

                #231;
                spi_clk <= 1;

                #263;
                spi_clk <= 0;
            end
        end

        #10000 $finish;
    end
endmodule
