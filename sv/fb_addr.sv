`default_nettype none
`timescale 1ns / 1ps

module fb_addr #(
    parameter integer PIX_PER_ADDR,
    parameter integer XY_WIDTH,
    parameter integer Y_ADDR_STRIDE,
    parameter integer ADDR_WIDTH
) (
    input  wire logic clk,
    input  wire logic rst,

    output      logic in_rdy,
    input  wire logic [XY_WIDTH-1:0] in_x,
    input  wire logic [XY_WIDTH-1:0] in_y,
    input  wire logic in_stb,

    output      logic [ADDR_WIDTH-1:0] out_addr,
    output      logic [$clog2(PIX_PER_ADDR):0] out_subaddr,
    output      logic out_stb,
    output      logic out_valid
);

    logic       in_stb_q1;
    logic [XY_WIDTH-1:0] in_y_qstb;

    always_ff @(posedge clk) begin
        // in_stb_q1 <= in_stb;

        // Capture Y at input strobe, for use after row address
        // calculation is done.
        if (in_stb)
            in_y_qstb <= in_y;
    end

    logic       divu_start;
    logic       divu_busy;
    logic       divu_done;
    logic       divu_valid;
    logic       divu_dbz;
    logic [XY_WIDTH-1:0] divu_a;
    logic [XY_WIDTH-1:0] divu_b;
    logic [XY_WIDTH-1:0] divu_val;
    logic [XY_WIDTH-1:0] divu_rem;

    always_comb begin
        in_rdy = !divu_busy;
        divu_start = in_stb;
        divu_a = in_x;
        divu_b = 5;
        // out_valid <= divu_valid;
    end

    divu_int #(
        .WIDTH(XY_WIDTH)
    ) divu_inst (
        .clk(clk),
        .rst(rst),
        .start(divu_start),
        .busy(divu_busy),
        .done(divu_done),
        .valid(divu_valid),
        .dbz(divu_dbz),
        .a(divu_a),
        .b(divu_b),
        .val(divu_val),
        .rem(divu_rem)
    );

    always_ff @(posedge clk) begin
        if (rst) begin
            out_addr <= 0;
            out_subaddr <= 0;
            out_stb <= 0;
            out_valid <= 0;
        end else begin
            if (divu_done) begin
                out_addr <= (ADDR_WIDTH)'(divu_val) + (in_y_qstb * (ADDR_WIDTH)'(Y_ADDR_STRIDE));
                out_subaddr <= divu_rem[$clog2(PIX_PER_ADDR):0];
            end
            out_stb <= divu_done;
            out_valid <= divu_valid;
        end
    end

endmodule
