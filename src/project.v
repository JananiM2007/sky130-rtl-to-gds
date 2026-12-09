`default_nettype none

module tt_um_jananim2007_alu (
    input  wire [7:0] ui_in,    // 8-bit data input
    output wire [7:0] uo_out,   // 8-bit registered ALU result
    input  wire [7:0] uio_in,   // [1:0] mode, [4:2] opcode
    output wire [7:0] uio_out,  // [5] Zero, [6] Carry, [7] Negative
    output wire [7:0] uio_oe,   // Upper 3 bits output, lower 5 bits input
    input  wire       ena,      // Always 1 when design is powered
    input  wire       clk,      // Clock
    input  wire       rst_n     // Synchronous active-low reset
);

    // Stage 1: Input pipeline registers (breaks external input delay from ALU cone)
    reg [7:0] ui_in_q;
    reg [1:0] mode_q;
    reg [2:0] opcode_q;

    // Stage 2: Operand & output registers
    reg [7:0] reg_a, reg_b, result;
    reg       flag_c, flag_n;

    reg [8:0] alu_wide;

    always @(*) begin
        alu_wide = 9'd0;
        case (opcode_q)
            3'b000: alu_wide = {1'b0, reg_a} + {1'b0, reg_b}; // ADD
            3'b001: alu_wide = {1'b0, reg_a} - {1'b0, reg_b}; // SUB
            3'b010: alu_wide = {1'b0, reg_a & reg_b};         // AND
            3'b011: alu_wide = {1'b0, reg_a | reg_b};         // OR
            3'b100: alu_wide = {1'b0, reg_a ^ reg_b};         // XOR
            3'b101: alu_wide = {1'b0, ~reg_a};                // NOT
            3'b110: alu_wide = {reg_a[7], reg_a[6:0], 1'b0};  // SHL
            3'b111: alu_wide = {reg_a[0], 1'b0, reg_a[7:1]};  // SHR
        endcase
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            ui_in_q  <= 8'd0;
            mode_q   <= 2'b00;
            opcode_q <= 3'b000;
            reg_a    <= 8'd0;
            reg_b    <= 8'd0;
            result   <= 8'd0;
            flag_c   <= 1'b0;
            flag_n   <= 1'b0;
        end else begin
            // Stage 1: Latch external inputs
            ui_in_q  <= ui_in;
            mode_q   <= uio_in[1:0];
            opcode_q <= uio_in[4:2];

            // Stage 2: Execute on registered control & data
            case (mode_q)
                2'b01: reg_a <= ui_in_q;
                2'b10: reg_b <= ui_in_q;
                2'b11: begin
                    result <= alu_wide[7:0];
                    flag_c <= alu_wide[8];
                    flag_n <= alu_wide[7];
                end
                default: ; // 2'b00: Hold
            endcase
        end
    end

    // Compute Zero flag from registered result to remove 3-level OR tree from ALU critical path
    wire flag_z = (result == 8'd0);

    assign uo_out  = result;
    assign uio_out = {flag_n, flag_c, flag_z, 5'b00000};
    assign uio_oe  = 8'b1110_0000;

    wire _unused = &{ena, uio_in[7:5], 1'b0};

endmodule
