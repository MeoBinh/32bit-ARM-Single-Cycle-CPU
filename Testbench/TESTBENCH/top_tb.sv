`timescale 1ns/1ps

module top_tb;

    logic clk;
    logic reset;

    // --- Internal DUT signals for simulation observation ---
    logic [31:0] Instr_out;
    logic [31:0] PC_out;
    logic [31:0] ALUResult_out;
    logic [31:0] WriteData_out;
    logic [31:0] ReadData_out;
    logic [31:0] SrcA_out;
    logic [31:0] SrcB_out;
    logic [31:0] ExtImm_out;
    logic [31:0] RD1_out;
    logic [31:0] RD2_out;

    logic        PCSrc_out;
    logic        MemtoReg_out;
    logic        MemWrite_out;
    logic        RegWrite_out;
    logic        ALUSrc_out;
    logic [1:0] ALUControl_out;
    logic [1:0] ImmSrc_out;
    logic [1:0] RegSrc_out;
    logic        N_out, Z_out, C_out, V_out;

    // --- Instantiate top module ---
    top dut (
        .clk(clk),
        .reset(reset)
    );

    // Observe existing signals without adding hardware ports to top.
    assign Instr_out     = dut.Instr;
    assign PC_out        = dut.PC;
    assign ALUResult_out = dut.ALUResult;
    assign WriteData_out = dut.WriteData;
    assign ReadData_out  = dut.ReadData;
    assign SrcA_out      = dut.SrcA;
    assign SrcB_out      = dut.SrcB;
    assign ExtImm_out    = dut.ExtImm;
    assign RD1_out       = dut.RD1;
    assign RD2_out       = dut.RD2;
    assign PCSrc_out     = dut.PCSrc;
    assign MemtoReg_out  = dut.MemtoReg;
    assign MemWrite_out  = dut.MemWrite;
    assign RegWrite_out  = dut.RegWrite;
    assign ALUSrc_out    = dut.ALUSrc;
    assign ALUControl_out = dut.ALUControl;
    assign ImmSrc_out    = dut.ImmSrc;
    assign RegSrc_out    = dut.RegSrc;
    assign N_out         = dut.N;
    assign Z_out         = dut.Z;
    assign C_out         = dut.C;
    assign V_out         = dut.V;

    // -------- CLOCK GENERATION ------------
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // Chu kỳ 10ns (100 MHz)
    end

    // -------- RESET SEQUENCE ------------
    initial begin
        reset = 1'b1;   // Kích hoạt Reset
        #22;            // Giữ Reset trong 22ns (hơn 2 chu kỳ clock)
        reset = 1'b0;   // Nhả Reset
    end

    // -------- INSTRUCTION DECODER FOR LOGGING ------------
    // Hàm này giúp hiển thị tên lệnh (String) thay vì mã Hex khó đọc
    function automatic logic [80*8:1] decode_instr(input logic [31:0] instr);
        logic [1:0] op;       // Opcode chính (Bit 27:26)
        logic [3:0] cmd;      // Command cho lệnh tính toán (Bit 24:21)
        logic       l_bit;    // Bit L để phân biệt LDR/STR (Bit 20)
        begin
            op    = instr[27:26];
            cmd   = instr[24:21];
            l_bit = instr[20];

            case (op)
                2'b00: begin
                    case (cmd)
                        4'b0100: decode_instr = "ADD";
                        4'b0010: decode_instr = "SUB";
                        4'b0000: decode_instr = "AND";
                        4'b1100: decode_instr = "ORR";
                        default: decode_instr = "UNKNOWN_DP";
                    endcase
                end
                2'b01: begin
                    if (l_bit)
                        decode_instr = "LDR"; // Load
                    else
                        decode_instr = "STR"; // Store
                end
                2'b10: begin
                    decode_instr = "B";
                end
                default: decode_instr = "UNKNOWN";
            endcase
        end
    endfunction

    // -------- SIMULATION CONTROL ----------
    initial begin

        $display("==== ARM CPU SIMULATION START ====");
        #250; // Chạy mô phỏng trong 250ns (đủ cho khoảng 20 lệnh)
        $display("==== SIMULATION FINISHED ====");
        $finish;
    end

    // ---------- LOGGING PER CYCLE ------------
    integer cycle = 0;

    // Sử dụng negedge clk để log dữ liệu sau khi mọi thứ đã ổn định trong chu kỳ đó
    // hoặc posedge nếu muốn xem giá trị ngay khi clock đánh lên.
    always @(posedge clk) begin
        if (!reset) begin // Chỉ log khi đã hết reset
            $display("\n===== Cycle %0d (Time: %0t ns) =====", cycle, $time);
            $display(" PC        = %h", PC_out);
            $display(" Instr     = %h  --> %s", Instr_out, decode_instr(Instr_out));

            // Hiển thị các giá trị quan trọng
            if (MemWrite_out)
                $display(" [MEM] WRITE: Data %h -> Addr %h", WriteData_out, ALUResult_out);
            else if (RegWrite_out)
                $display(" [REG] WRITE: Data %h (Result of ALU/Mem)", ALUResult_out); // Đơn giản hóa, thực tế có thể là Mem data

            $display(" ALU: SrcA=%h  SrcB=%h  Result=%h", SrcA_out, SrcB_out, ALUResult_out);
            $display(" Flags: N=%b Z=%b C=%b V=%b | PCSrc=%b", N_out, Z_out, C_out, V_out, PCSrc_out);

            cycle = cycle + 1;
        end
    end

endmodule
