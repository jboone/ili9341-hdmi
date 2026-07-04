`default_nettype none
`timescale 1ns / 1ps

module cmd_tb();
    integer i;
    integer f_in_handle, f_in_result;

    parameter CLK_SYS_PERIOD = 39.777247;   // 25.14 MHz
    parameter CLK_SPI_PERIOD = 50.000000;   // 20.00 MHz

    logic clk_sys;
    logic rst_sys;

    logic       data_cmd_n;
    logic       data_in_stb;
    logic [7:0] data_in;

    cmd dut (
        .clk(clk_sys),
        .rst(rst_sys),

        .data_cmd_n(data_cmd_n),
        .data_in_stb(data_in_stb),
        .data_in(data_in)
    );

    always #(CLK_SYS_PERIOD / 2) clk_sys = ~clk_sys;

    initial begin
        $dumpfile("out/cmd_tb.lxt");
        $dumpvars(0, cmd_tb);
    end

    logic       f_in_data_cmd_n;
    logic [7:0] f_in_data_in;

    initial begin
        i = 0;

        clk_sys <= 1;
        rst_sys <= 1;

        data_cmd_n <= 0;
        data_in_stb <= 0;
        data_in <= 0;

        #100 rst_sys <= 0;

        f_in_handle = $fopen("tb/cmd_input.csv", "r");
        while (1) begin
            @(posedge clk_sys) #10;
            f_in_result = $fscanf(f_in_handle, "%h,%h", f_in_data_cmd_n, f_in_data_in);
            if (f_in_result == 0) begin
                data_in_stb <= 0;
                break;
            end else begin
                data_cmd_n <= f_in_data_cmd_n;
                data_in_stb <= 1;
                data_in <= f_in_data_in;
            end
            i = i + 1;
        end

        #100 $finish;
    end
endmodule
