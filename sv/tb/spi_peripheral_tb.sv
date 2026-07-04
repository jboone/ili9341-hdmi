`default_nettype none
`timescale 1ns / 1ps

module spi_peripheral_tb();
    // parameter SPI_CLK_PERIOD = 50.137031;    // 20.00-ish MHz
    parameter SYS_CLK_PERIOD = 39.777247;    // 25.14 MHz

    logic sys_clk;
    logic sys_rst;

    logic spi_cs_n;
    logic spi_clk;
    logic spi_mosi;
    // logic spi_miso;

    logic d_cx;

    // logic spi_mosi_q;
    // logic d_cx_q;

    // always_ff @(posedge spi_clk) begin
    //     spi_mosi_q <= #15 spi_mosi;
    //     d_cx_q <= #15 d_cx;
    // end

    spi_peripheral dut (
        .spi_cs_n(spi_cs_n),
        .spi_clk(spi_clk),
        .spi_mosi(spi_mosi),
        // .spi_miso(spi_miso),
        .spi_d_cx(d_cx),

        .sys_clk(sys_clk),
        .sys_rst(sys_rst)
    );

    // always #(SPI_CLK_PERIOD / 2) spi_clk = ~spi_clk;
    always #(SYS_CLK_PERIOD / 2) sys_clk = ~sys_clk;

    initial begin
        $dumpfile("out/spi_peripheral_tb.lxt");
        $dumpvars(0, spi_peripheral_tb);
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
        spi_mosi <= 1'bz;
        d_cx <= 1;

        #100 sys_rst <= 1;

        #500 sys_rst <= 0;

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

                #47;
                spi_clk <= 1;

                #52;
                spi_clk <= 0;
            end
        end

        #1000 $finish;
    end
endmodule
