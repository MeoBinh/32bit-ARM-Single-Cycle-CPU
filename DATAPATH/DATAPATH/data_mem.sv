module data_mem(
  input  logic        clk,
  input  logic        WE,                // Write Enable lấy từ MemWrite của Control Unit
  input  logic [31:0] A,          // Address
  input  logic [31:0] WD,         // Write Data
  output logic [31:0] ReadData // Read Data
);

  // Bộ nhớ RAM 256 ô, mỗi ô 32-bit ,thiết kế mô phỏng nên ta chỉ cần 8 bit(255 ô) để đánh địa chỉ. ứng với 1KB bộ nhớ
  logic [31:0] ram [0:511];
  integer i;

  // Khởi tạo RAM về 0
  initial begin
    for (i = 0; i < 256; i = i + 1)
      ram[i] = 32'b0;
  end

  // Ghi dữ liệu vào RAM khi WE = 1 tại cạnh lên của clk
  // Keep always: ram is also written by the initialization block above.
  always @(posedge clk) begin
    if (WE)
      ram[A[9:2]] <= WD; 

  // Đọc dữ liệu từ RAM
  always_comb begin
    ReadData = ram[A[9:2]];
  end

  endmodule
