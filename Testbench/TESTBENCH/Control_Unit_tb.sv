`timescale 1ns/1ps

module tb_Control_Unit;
    logic clk;
    logic reset;
    logic [3:0] Rd;
    logic [1:0] Op;
    logic [5:0] Funct;
    logic [3:0] Cond;
    logic N, Z, C, V;
    logic PCSrc, MemtoReg, MemWrite, RegWrite, ALUSrc;
    logic [1:0] ALUControl, ImmSrc, RegSrc;
    logic [3:0] stored_nzcv;
    int checks = 0;

    Control_Unit dut (
        .clk(clk), .reset(reset), .Rd(Rd), .Op(Op), .Funct(Funct), .Cond(Cond),
        .N(N), .Z(Z), .C(C), .V(V), .PCSrc(PCSrc), .MemtoReg(MemtoReg),
        .MemWrite(MemWrite), .ALUControl(ALUControl), .ImmSrc(ImmSrc),
        .RegWrite(RegWrite), .ALUSrc(ALUSrc), .RegSrc(RegSrc)
    );

    // Observe stored state for reset/write-enable checks; never force it.
    assign stored_nzcv = {dut.N_reg, dut.Z_reg, dut.C_reg, dut.V_reg};
    always #5 clk = ~clk;

    task automatic check(input string label, input logic condition);
        assert (condition === 1'b1)
        else $fatal(1,
            "CONTROL_UNIT_CHECK_FAILED %s: PCSrc=%b RegWrite=%b MemWrite=%b MemtoReg=%b ALUControl=%b ALUSrc=%b ImmSrc=%b RegSrc=%b stored_NZCV=%b",
            label, PCSrc, RegWrite, MemWrite, MemtoReg, ALUControl,
            ALUSrc, ImmSrc, RegSrc, stored_nzcv);
        checks++;
        $display("CONTROL_UNIT_CHECK_PASS %0d %s at %0t", checks, label, $time);
    endtask

    // Change instruction fields away from the active clock edge and allow
    // combinational decoding to settle before checking its outputs.
    task automatic drive_instruction(
        input logic [1:0] opcode,
        input logic [5:0] function_bits,
        input logic [3:0] condition_code,
        input logic [3:0] destination
    );
        @(negedge clk);
        Op = opcode;
        Funct = function_bits;
        Cond = condition_code;
        Rd = destination;
        #1;
    endtask

    initial begin
        $timeformat(-9, 0, " ns", 0);
        clk = 0;
        reset = 1;
        Rd = 2;
        Op = 2'b00;
        Funct = 6'b001000;
        Cond = 4'b1110;
        {N, Z, C, V} = 4'b0000;
        #1;
        check("initial reset", stored_nzcv === 4'b0000);
        #1;
        reset = 0;

        drive_instruction(2'b00, 6'b001000, 4'b1110, 4'd2);
        check("ADD register", RegWrite && !MemWrite && !PCSrc && !MemtoReg
              && ALUControl == 2'b00 && !ALUSrc && ImmSrc == 2'b00 && RegSrc == 2'b00);
        drive_instruction(2'b00, 6'b101000, 4'b1110, 4'd2);
        check("ADD immediate", RegWrite && !MemWrite && !PCSrc && !MemtoReg
              && ALUControl == 2'b00 && ALUSrc && ImmSrc == 2'b00);
        drive_instruction(2'b00, 6'b000100, 4'b1110, 4'd2);
        check("SUB", RegWrite && !MemWrite && ALUControl == 2'b01 && !ALUSrc);
        drive_instruction(2'b00, 6'b000000, 4'b1110, 4'd2);
        check("AND", RegWrite && !MemWrite && ALUControl == 2'b10);
        drive_instruction(2'b00, 6'b011000, 4'b1110, 4'd2);
        check("ORR", RegWrite && !MemWrite && ALUControl == 2'b11);

        // Memory decoding uses Funct[0] as L: one for LDR, zero for STR.
        drive_instruction(2'b01, 6'b000001, 4'b1110, 4'd2);
        check("LDR", RegWrite && !MemWrite && !PCSrc && MemtoReg && ALUSrc
              && ALUControl == 2'b00 && ImmSrc == 2'b01 && RegSrc == 2'b00);
        drive_instruction(2'b01, 6'b000000, 4'b1110, 4'd2);
        check("STR", !RegWrite && MemWrite && !PCSrc && ALUSrc
              && ALUControl == 2'b00 && ImmSrc == 2'b01 && RegSrc == 2'b10);
        drive_instruction(2'b10, 6'b000000, 4'b1110, 4'd2);
        check("branch AL", PCSrc && !RegWrite && !MemWrite && ALUSrc
              && ImmSrc == 2'b10 && RegSrc == 2'b01);
        drive_instruction(2'b00, 6'b001000, 4'b1110, 4'd15);
        check("ADD writes PC", PCSrc && RegWrite && !MemWrite);

        // Prime Z through an unconditional flag-writing instruction (S=1)
        // and a rising clock edge before testing EQ.
        drive_instruction(2'b00, 6'b001001, 4'b1110, 4'd2);
        {N, Z, C, V} = 4'b0110;
        @(posedge clk);
        #1;
        check("ADDS stores NZCV", stored_nzcv === 4'b0110);

        drive_instruction(2'b00, 6'b001000, 4'b0000, 4'd2);
        {N, Z, C, V} = 4'b0000;
        @(posedge clk);
        #1;
        check("EQ uses stored Z; S=0 preserves flags", RegWrite && !MemWrite
              && !PCSrc && stored_nzcv === 4'b0110);

        drive_instruction(2'b00, 6'b001001, 4'b1110, 4'd2);
        {N, Z, C, V} = 4'b0000;
        @(posedge clk);
        #1;
        check("ADDS clears stored Z", stored_nzcv === 4'b0000);

        // A failed condition must suppress both side effects and flag writes.
        drive_instruction(2'b00, 6'b001001, 4'b0000, 4'd2);
        {N, Z, C, V} = 4'b0110;
        @(posedge clk);
        #1;
        check("failed EQ suppresses register/flag writes", !RegWrite && !MemWrite
              && !PCSrc && stored_nzcv === 4'b0000);
        drive_instruction(2'b01, 6'b000000, 4'b0000, 4'd2);
        check("failed EQ suppresses STR", !MemWrite && !RegWrite && !PCSrc);
        drive_instruction(2'b10, 6'b000000, 4'b0000, 4'd2);
        check("failed EQ suppresses branch", !PCSrc && !RegWrite && !MemWrite);

        drive_instruction(2'b00, 6'b001001, 4'b1110, 4'd2);
        {N, Z, C, V} = 4'b0110;
        @(posedge clk);
        #1;
        check("nonzero flags before reset", stored_nzcv === 4'b0110);
        #1;
        reset = 1;
        #1;
        check("asynchronous reset between clock edges", stored_nzcv === 4'b0000);
        #2;

        $display("CONTROL_UNIT_CHECKS_PASSED count=%0d", checks);
        $finish;
    end
endmodule
