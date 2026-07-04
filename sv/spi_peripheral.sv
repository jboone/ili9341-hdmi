`default_nettype none
`timescale 1ns / 1ps

module spi_peripheral (
    input  wire logic spi_cs_n,
    input  wire logic spi_clk,
    input  wire logic spi_mosi,
    input  wire logic spi_d_cx,

    input  wire logic sys_clk,
    input  wire logic sys_rst,

    output      logic [7:0]  sys_out_data,
    output      logic        sys_out_d_cx,
    output      logic        sys_out_stb
);

    // typedef enum logic {
    //     Command = 1'b0,
    //     Data    = 1'b1
    // } D_CX;

    logic [2:0] spi_clk_q;
    logic [2:0] spi_cs_n_q;
    logic [2:0] spi_mosi_q;
    logic [2:0] spi_d_cx_q;

    logic       spi_cs_n_assert;
    logic       spi_cs_n_deassert;

    logic       spi_clk_rose;
    logic       spi_clk_fell;

    always_ff @(posedge sys_clk) begin
        if (sys_rst) begin
            spi_clk_q <= 0;
            spi_cs_n_q <= 3'b111;
            spi_mosi_q <= 0;
            spi_d_cx_q <= 2'b11;

            spi_cs_n_assert <= 0;
            spi_cs_n_deassert <= 0;

            spi_clk_rose <= 0;
            spi_clk_fell <= 0;
        end else begin
            spi_clk_q  <= {  spi_clk_q[1:0],  spi_clk  };
            spi_cs_n_q <= { spi_cs_n_q[1:0], spi_cs_n };
            spi_mosi_q <= { spi_mosi_q[1:0], spi_mosi };
            spi_d_cx_q <= { spi_d_cx_q[1:0], spi_d_cx };

            spi_cs_n_assert   <= !spi_cs_n_q[0] &&  spi_cs_n_q[1];
            spi_cs_n_deassert <=  spi_cs_n_q[0] && !spi_cs_n_q[1];

            spi_clk_rose <=  spi_clk_q[0] && !spi_clk_q[1];
            spi_clk_fell <= !spi_clk_q[0] &&  spi_clk_q[1];
        end
    end

    logic [7:0] spi_shift;
    logic [7:0] bit_hot;

    wire  [7:0] spi_shift_next = { spi_shift[6:0], spi_mosi_q[1] };

    always_ff @(posedge sys_clk) begin
        sys_out_stb <= 0;

        if (sys_rst) begin
            sys_out_data <= 0;
            sys_out_d_cx <= 1;

            spi_shift <= 0;
            bit_hot <= 0;
        end else begin
            if (spi_cs_n_assert) begin
                bit_hot <= 1;
            end

            if (spi_cs_n_deassert) begin
                bit_hot <= 0;
            end

            if (spi_clk_rose) begin
                // Capture
                spi_shift <= spi_shift_next;
                bit_hot <= { bit_hot[6:0], bit_hot[7] };

                if (bit_hot[7]) begin
                    sys_out_data <= spi_shift_next;
                    sys_out_d_cx <= spi_d_cx_q[1];
                    sys_out_stb <= 1;
                end
            end
        end
    end

endmodule
