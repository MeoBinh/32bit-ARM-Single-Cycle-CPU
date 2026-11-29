`timescale 1ns / 1ps



module Instruction_Memory(
    input  logic [31:0] A,      // Address (Địa chỉ từ PC)
    output logic [31:0] RD      // Read Data (Lệnh đọc ra)
    );

    logic [31:0] mem[63:0];

    assign RD = mem[A[31:2]];

    initial begin

        $readmemh("memfile.dat", mem);
    end

endmodule
