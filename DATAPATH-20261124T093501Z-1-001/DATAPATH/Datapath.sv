`timescale 1ns/1ps

module Datapath(
    input  logic        clk,
    input  logic        reset,
    input  logic        PCSrc,
    input  logic        MemtoReg,
    input  logic        MemWrite,
    input  logic        ALUSrc,
    input  logic [1:0] ALUControl,
    input  logic [1:0] ImmSrc,
    input  logic        RegWrite,
    input  logic [1:0] RegSrc,

    // Outputs
    output logic [31:0] Instr,
    output logic [31:0] PC,
    output logic [31:0] ALUResult,
    output logic [31:0] WriteData,
    output logic [31:0] ReadData,
    output logic [31:0] SrcA,
    output logic [31:0] SrcB,
    output logic [31:0] ExtImm,
    output logic [31:0] RD1,
    output logic [31:0] RD2,
    output logic        N,
    output logic        Z,
    output logic        C,
    output logic        V
);

    // Internal signals
    logic [31:0] PCNext, PCPlus4, PCPlus8;
    logic [31:0] Result;
    logic [31:0] RD;
    logic [3:0] RA1, RA2;

    // Program Counter
    logic [31:0] PCReg = 0;
    assign PC = PCReg;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            PCReg <= 0;
        end else begin
            PCReg <= PCNext;
        end
    end

    assign PCPlus4 = PC + 32'd4;
    assign PCPlus8 = PC + 32'd8;

    // Instruction Memory
    Instruction_Memory imem(
        .A(PC),
        .RD(RD)
    );

    assign Instr = RD;

    // Mux for register selection
    mux #(.N(4)) muxA (
        .a(RD[19:16]),  // Nhánh 0: thanh ghi nguồn 1 (Rn)
        .b(4'b1111),			// Nhánh 1: số 15 (R15) - dùng cho lệnh Branch (B)
        .sel(RegSrc[0]),
        .y(RA1)
    );

    mux #(.N(4)) muxB (
        .a(RD[3:0]),		// Nhánh 0: thanh ghi nguồn 2 (Rm)
        .b(RD[15:12]),	// Nhánh 1: thanh ghi đích (Rd) - dùng riêng cho lệnh STR
        .sel(RegSrc[1]),
        .y(RA2)
    );

    // Register File
    Register_file rf (
        .clk(clk),
        .WE3(RegWrite),
        .A1(RA1),
        .A2(RA2),
        .A3(RD[15:12]),
        .R15(PCPlus8),
        .WD3(Result),
        .RD1(RD1),
        .RD2(RD2)
    );

    assign SrcA = RD1;
    assign WriteData = RD2;

    // Immediate Extender
    Extender ext (
        .Instr(RD[23:0]),
        .ImmSrc(ImmSrc),
        .ExtImm(ExtImm)
    );

    // Mux for ALU B input     => ALUsrc 
    mux #(.N(32)) muxSrcB (
        .a(RD2),				//0
        .b(ExtImm),       //1
        .sel(ALUSrc),
        .y(SrcB)
    );

    // ALU
    alu ALU_inst (
        .A(SrcA),
        .B(SrcB),
        .ALUControl(ALUControl),
        .Result(ALUResult),
        .N(N),
        .Z(Z),
        .C(C),
        .V(V)
    );

    // Data Memory
    data_mem dmem (
        .clk(clk),
        .WE(MemWrite),
        .A(ALUResult),
        .WD(WriteData),
        .ReadData(ReadData)
    );

    // Mux for writeback
    mux #(.N(32)) muxResult (
        .a(ALUResult),
        .b(ReadData),
        .sel(MemtoReg),
        .y(Result)
    );

    // Mux for PC update
    mux #(.N(32)) muxPC (
        .a(PCPlus4),
        .b(Result),
        .sel(PCSrc),
        .y(PCNext)
    );

endmodule
