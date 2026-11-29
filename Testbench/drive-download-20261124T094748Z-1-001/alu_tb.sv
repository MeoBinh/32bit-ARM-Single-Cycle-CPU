`timescale 1ns/1ps

module alu_tb;
    logic [31:0] A;
    logic [31:0] B;
    logic [1:0] ALUControl;
    logic [31:0] Result;
    logic N, Z, C, V;
    int checks = 0;

    alu uut (
        .A(A), .B(B), .ALUControl(ALUControl),
        .Result(Result), .N(N), .Z(Z), .C(C), .V(V)
    );

    // Expected results and NZCV are explicit reference vectors, independent
    // of the implementation's carry/overflow expressions.
    task automatic check_case(
        input string label,
        input logic [1:0] operation,
        input logic [31:0] operand_a,
        input logic [31:0] operand_b,
        input logic [31:0] expected_result,
        input logic [3:0] expected_nzcv
    );
        ALUControl = operation;
        A = operand_a;
        B = operand_b;
        #10;
        assert ({Result, N, Z, C, V} === {expected_result, expected_nzcv})
        else $fatal(1,
            "ALU_CHECK_FAILED %s: A=%h B=%h result=%h NZCV=%b; expected result=%h NZCV=%b",
            label, A, B, Result, {N, Z, C, V}, expected_result, expected_nzcv);
        checks++;
        $display("ALU_CHECK_PASS %0d %s at %0t: result=%h NZCV=%b",
                 checks, label, $time, Result, {N, Z, C, V});
    endtask

    initial begin
        $timeformat(-9, 0, " ns", 0);

        // The six original stimuli, now checked automatically.
        check_case("ADD ordinary", 2'b00, 32'd10, 32'd5, 32'd15, 4'b0000);
        check_case("ADD signed overflow", 2'b00, 32'd2000000000,
                   32'd2000000000, 32'd4000000000, 4'b1001);
        check_case("SUB with borrow", 2'b01, 32'd5, 32'd10,
                   32'hFFFFFFFB, 4'b1000);
        check_case("SUB signed overflow", 2'b01, -32'd2000000000,
                   32'd1500000000, 32'd794967296, 4'b0011);
        check_case("AND zero", 2'b10, 32'hF0F0F0F0, 32'h0F0F0F0F,
                   32'h00000000, 4'b0100);
        check_case("ORR", 2'b11, 32'hF0F0F0F0, 32'h0F0F0F0F,
                   32'hFFFFFFFF, 4'b1000);

        // Carry, equality, unsigned ordering and signed boundary cases.
        check_case("ADD unsigned carry", 2'b00, 32'hFFFFFFFF, 32'd1,
                   32'h00000000, 4'b0110);
        check_case("SUB without borrow", 2'b01, 32'd10, 32'd5,
                   32'd5, 4'b0010);
        check_case("SUB equal operands", 2'b01, 32'd5, 32'd5,
                   32'd0, 4'b0110);
        check_case("SUB zero minus one", 2'b01, 32'd0, 32'd1,
                   32'hFFFFFFFF, 4'b1000);
        check_case("SUB minimum signed minus one", 2'b01, 32'h80000000, 32'd1,
                   32'h7FFFFFFF, 4'b0011);
        check_case("ADD maximum signed plus one", 2'b00, 32'h7FFFFFFF, 32'd1,
                   32'h80000000, 4'b1001);
        check_case("SUB maximum signed minus negative one", 2'b01,
                   32'h7FFFFFFF, 32'hFFFFFFFF, 32'h80000000, 4'b1001);
        check_case("ADD carry and signed overflow", 2'b00,
                   32'h80000000, 32'h80000000, 32'd0, 4'b0111);

        $display("ALU_CHECKS_PASSED count=%0d", checks);
        $finish;
    end
endmodule
