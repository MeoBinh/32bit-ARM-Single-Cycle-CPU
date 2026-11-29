`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company:
// Engineer:
//
// Create Date: 21.11.2025 21:19:09
// Design Name:
// Module Name: Control_Unit
// Project Name:
// Target Devices:
// Tool Versions:
// Description:
//
// Dependencies:
//
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
//
//////////////////////////////////////////////////////////////////////////////////


module Control_Unit(
   input  logic        clk,
   input  logic        reset,
   input  logic [3:0] Rd,
   input  logic [1:0] Op,
   input  logic [5:0] Funct,
   input  logic [3:0] Cond,
   input  logic        N, Z, C, V,
   output logic        PCSrc,
   output logic        MemtoReg,
   output logic        MemWrite,
   output logic [1:0] ALUControl,
   output logic [1:0] ImmSrc,
   output logic        RegWrite,
   output logic        ALUSrc,
   output logic [1:0] RegSrc
    );
    //Internal
    logic PCS;
    logic RegW;
    logic MemW;
    logic CondEx;
    logic [1:0] FlagW;
    logic [1:0] FlagWrite;
    logic N_reg, Z_reg, C_reg, V_reg;

    //Combinational
    assign FlagWrite = FlagW & {CondEx, CondEx};
   assign PCSrc = PCS & CondEx;
   assign RegWrite = RegW & CondEx;
   assign MemWrite = MemW & CondEx;

    //Sequential
    always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
        N_reg <= 1'b0;
        Z_reg <= 1'b0;
        C_reg <= 1'b0;
        V_reg <= 1'b0;
    end else begin
        if (FlagWrite[1]) begin
            N_reg <= N;
            Z_reg <= Z;
        end
        if (FlagWrite[0]) begin
            C_reg <= C;
            V_reg <= V;
        end
    end
end

    Decoder decoder(
        .Rd(Rd),
        .Op(Op),
        .Funct(Funct),
        .PCS(PCS),
        .RegW(RegW),
        .MemW(MemW),
        .MemtoReg(MemtoReg),
        .ALUSrc(ALUSrc),
        .ImmSrc(ImmSrc),
        .RegSrc(RegSrc),
        .ALUControl(ALUControl),
        .FlagW(FlagW)
    );

    Condition_Check cond_check(
        .Cond(Cond),
        .N(N_reg), .Z(Z_reg), .C(C_reg), .V(V_reg),
        .CondEx(CondEx)
    );

endmodule
