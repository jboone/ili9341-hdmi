`default_nettype none
`timescale 1ns / 1ps

module cmd (
    input  wire logic        clk,
    input  wire logic        rst,

    input  wire logic        data_cmd_n,
    input  wire logic        data_in_stb,
    input  wire logic [ 7:0] data_in,

    output      logic [15:0] pixel_column,
    output      logic [15:0] pixel_page,

    output      logic [ 7:0] pixel_r,
    output      logic [ 7:0] pixel_g,
    output      logic [ 7:0] pixel_b,
    output      logic        pixel_stb
);

    typedef enum { //logic [1:0] {
        AWAIT_COMMAND,
        DATA
    } State;

    State state;

    typedef enum logic [7:0] {
        SoftwareReset             = 8'h01,
        MemoryAccessControl       = 8'h36,
        PixelFormatSet            = 8'h3a,
        SleepModeOn               = 8'h10,
        SleepModeOff              = 8'h11,
        InvertOff                 = 8'h20,
        InvertOn                  = 8'h21,
        DisplayOff                = 8'h28,
        DisplayOn                 = 8'h29,
        ColumnAddressSet          = 8'h2a,
        PageAddressSet            = 8'h2b,
        MemoryWrite               = 8'h2c,
        VerticalScrollDefine      = 8'h33,
        VerticalScrollAddr        = 8'h37,
        IdleModeOff               = 8'h38,
        IdleModeOn                = 8'h39,
        SetBrightness             = 8'h51,
        ContentAdaptiveBrightness = 8'h55,
        NormalModeFrameRate       = 8'hb1,
        IdleModeFrameRate         = 8'hb2
    } Command;

    Command command;

    logic [ 7:0] reg_madctl;

    logic [ 9:0] reg_sc;
    logic [ 9:0] reg_ec;

    logic [ 9:0] reg_sp;
    logic [ 9:0] reg_ep;

    logic [ 9:0] reg_c;
    logic [ 9:0] reg_p;

    // logic [17:0] data_count;
    logic [ 7:0] data_phase_1hot;
    logic        data_phase_odd;
    logic        data_phase_even;

    logic [15:0] pixel;

    wire command_phase = (data_cmd_n == 0);
    wire data_phase    = (data_cmd_n == 1);

    wire command_stb   = (command_phase & data_in_stb);
    wire data_stb      = (   data_phase & data_in_stb);

    wire reg_madctl_my  = reg_madctl[7];
    wire reg_madctl_mx  = reg_madctl[6];
    wire reg_madctl_mv  = reg_madctl[5];
    wire reg_madctl_ml  = reg_madctl[4];
    wire reg_madctl_bgr = reg_madctl[3];
    wire reg_madctl_mh  = reg_madctl[2];

    wire reg_madctl_my_top_to_bottom = (reg_madctl_my == 0);
    wire reg_madctl_my_bottom_to_top = (reg_madctl_my == 1);

    wire reg_madctl_mx_left_to_right = (reg_madctl_mx == 0);
    wire reg_madctl_mx_right_to_left = (reg_madctl_mx == 1);

    wire reg_madctl_mv_normal_mode  = (reg_madctl_mv == 0);
    wire reg_madctl_mv_reverse_mode = (reg_madctl_mv == 1);

    assign data_phase_even = ~data_phase_odd;

    assign pixel_column = reg_c;
    assign pixel_page   = reg_p;

    assign pixel_r = { pixel[15:11], pixel[15:13] };
    assign pixel_g = { pixel[10: 5], pixel[10: 9] };
    assign pixel_b = { pixel[ 4: 0], pixel[ 4: 2] };

    always_ff @(posedge clk) begin
        pixel_stb <= 0;

        if (rst) begin
            state <= AWAIT_COMMAND;
            // Power On Sequence / HW Reset
            reg_madctl <= 8'h00;

            reg_sc <= 16'h0000;
            reg_ec <= 16'h00ef;
            reg_sp <= 16'h0000;
            reg_ep <= 16'h00ef;

            reg_c <= 0;
            reg_p <= 0;

            // data_count <= 0;
            data_phase_1hot <= 0;
            data_phase_odd <= 0;

            pixel <= 0;
        end else begin
            // Regardless of state, if we get a command strobe, record it and
            // enter the data state.
            if (command_stb) begin
                command <= Command'(data_in);
                // data_count <= 0;
                data_phase_1hot <= 1;
                data_phase_odd <= 0;
                state <= DATA;
            end else if (data_stb && (state == DATA)) begin
                // data_count <= data_count + 1;
                data_phase_1hot <= { data_phase_1hot[6:0], 1'b0 };
                data_phase_odd <= data_phase_even;

                case (command)
                    ColumnAddressSet: begin
                        if (data_phase_1hot[0]) reg_sc[ 9:8] <= data_in;
                        if (data_phase_1hot[1]) reg_sc[ 7:0] <= data_in;
                        if (data_phase_1hot[2]) reg_ec[ 9:8] <= data_in;
                        if (data_phase_1hot[3]) reg_ec[ 7:0] <= data_in;
                        if (data_phase_1hot[3]) state <= AWAIT_COMMAND;
                    end

                    PageAddressSet: begin
                        if (data_phase_1hot[0]) reg_sp[ 9:8] <= data_in;
                        if (data_phase_1hot[1]) reg_sp[ 7:0] <= data_in;
                        if (data_phase_1hot[2]) reg_ep[ 9:8] <= data_in;
                        if (data_phase_1hot[3]) reg_ep[ 7:0] <= data_in;
                        if (data_phase_1hot[3]) state <= AWAIT_COMMAND;
                    end

                    MemoryWrite: begin
                        if (data_phase_even) begin
                            if (data_phase_1hot[0]) begin
                                reg_c <= reg_sc;
                                reg_p <= reg_sp;
                            end else begin
                                if (reg_c >= reg_ec) begin
                                    reg_c <= reg_sc;
                                    if (reg_p >= reg_ep) begin
                                        // "extra pixels are ignored"
                                        state <= AWAIT_COMMAND;
                                    end else begin
                                        reg_p <= reg_p + 1;
                                    end
                                end else begin
                                    reg_c <= reg_c + 1;
                                end
                            end
                            pixel[15:8] <= data_in;
                        end else begin
                            pixel[ 7:0] <= data_in;
                            pixel_stb <= 1;
                        end
                    end

                    MemoryAccessControl: begin
                        if (data_phase_1hot[0]) begin
                            reg_madctl <= data_in;
                            state <= AWAIT_COMMAND;
                        end
                    end

                    default: begin
                        // Unrecognized commands are ignored.
                        state <= AWAIT_COMMAND;
                    end
                endcase
            end
        end
    end

endmodule
