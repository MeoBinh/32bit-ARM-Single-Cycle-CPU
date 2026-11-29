# 32-bit Single-Cycle ARM Processor (SystemVerilog)

Thiết kế, tổng hợp và kiểm chứng bộ xử lý **ARM 32-bit đơn chu kỳ (Single-Cycle)** bằng ngôn ngữ mô tả phần cứng **SystemVerilog**, thực hiện tổng hợp RTL trên **Intel Quartus Prime** và mô phỏng kiểm thử trên **ModelSim**.

---

## 1. Sơ đồ kiến trúc tổng quan (Architecture)

![ARM Single-Cycle Architecture](architecture.jpg)

Bộ xử lý được chia thành hai khối chính phối hợp thực thi trọn vẹn mỗi lệnh trong đúng **1 chu kỳ xung nhịp**:

### Khối xử lý dữ liệu (`Datapath`)
* **Program Counter (`PC`) & Bộ cộng địa chỉ:** Thanh ghi `PC` lưu địa chỉ lệnh hiện tại. Hai bộ cộng nối tiếp tính `PC + 4` (lệnh kế tiếp) và `PC + 8` (giá trị `R15` theo chuẩn pipeline 3 tầng của kiến trúc ARM).
* **Instruction Memory (`ROM`):** Bộ nhớ chỉ đọc lưu trữ mã máy 32-bit, xuất lệnh `Instr[31:0]` tương ứng với địa chỉ `PC`.
* **Register File:** Gồm 16 thanh ghi 32-bit (`R0`–`R15`), hỗ trợ **đọc tổ hợp** đồng thời 2 toán hạng (`RD1`, `RD2`) và **ghi đồng bộ** tại sườn lên xung nhịp (`CLK`) khi `RegWrite = 1`. Thanh ghi `R15` nối trực tiếp với `PC + 8`.
* **Extender (`Extend`):** Mở rộng hằng số tức thời (`Immediate`) từ lệnh lên đủ 32-bit theo 3 chế độ (`ImmSrc`): mở rộng không dấu 8-bit cho lệnh tính toán, 12-bit cho lệnh truy xuất bộ nhớ, và mở rộng có dấu kèm dịch trái 2 bit (`imm24 << 2`) cho lệnh nhảy.
* **Khối tính toán số học & logic (`ALU`):** Thực hiện 4 phép toán chính (`ADD`, `SUB`, `AND`, `ORR`) trên hai toán hạng 32-bit `SrcA` và `SrcB`, đồng thời xuất ra 4 cờ trạng thái **`ALUFlags` (`N`, `Z`, `C`, `V`)** phục vụ rẽ nhánh có điều kiện.
* **Data Memory (`RAM`):** Bộ nhớ dữ liệu 32-bit hỗ trợ đọc dữ liệu cho lệnh `LDR` và ghi đồng bộ theo sườn lên `CLK` cho lệnh `STR` khi `MemWrite = 1`.

### Khối điều khiển (`Control Unit`)
* **Main Decoder:** Giải mã trường `Op[1:0]` và bit `Funct` để định tuyến đường đi dữ liệu thông qua các tín hiệu `RegSrc`, `ImmSrc`, `ALUSrc`, `MemtoReg`, `RegW`, `MemW` và `Branch`.
* **ALU Decoder:** Giải mã `Funct[4:1]` (`cmd`) để chọn phép toán `ALUControl[1:0]` và quyết định việc cập nhật thanh ghi cờ (`FlagW[1:0]`) dựa trên bit `S` (`Funct[0]`).
* **PC Logic:** Kích hoạt tín hiệu nhảy `PCS` khi thực thi lệnh nhánh (`Branch = 1`) hoặc khi lệnh ghi trực tiếp vào thanh ghi `R15` (`Rd == 4'd15` và `RegW = 1`).
* **Condition Check:** Đối chiếu 4 bit điều kiện `Cond[3:0]` (`Instr[31:28]`) với 4 cờ trạng thái đã lưu (`N`, `Z`, `C`, `V`) để xuất tín hiệu cho phép thực thi `CondEx`, qua đó bảo vệ thanh ghi, bộ nhớ và bộ đếm `PC` khỏi các lệnh không thỏa điều kiện (`RegWrite`, `MemWrite`, `PCSrc`).

---

## 2. Tập lệnh hỗ trợ (Supported Instruction Set)

| Nhóm lệnh | Lệnh tiêu biểu | Chức năng |
| :--- | :--- | :--- |
| **Data Processing** | `ADD`, `SUB`, `AND`, `ORR`, `ADDS`, `SUBS` | Tính toán số học/logic giữa thanh ghi với thanh ghi hoặc hằng số (`Immediate`), hỗ trợ cập nhật cờ khi có hậu tố `S`. |
| **Memory Access** | `LDR`, `STR` | Đọc dữ liệu từ RAM vào thanh ghi (`LDR`) và ghi dữ liệu từ thanh ghi xuống RAM (`STR`) theo địa chỉ offset. |
| **Branch** | `B`, `BEQ`, `BNE`, `BGT`, `BLT`, `BGE`, `BLE`... | Hỗ trợ nhảy không điều kiện (`AL`) và đầy đủ **14 điều kiện rẽ nhánh** dựa trên thanh ghi cờ trạng thái. |

---

## 3. Kiểm chứng & Mô phỏng (Verification)

Dự án áp dụng phương pháp kiểm chứng phân tầng (**Bottom-Up Verification**) trên ModelSim:
* **Unit Test (`alu_tb.sv`, `Control_Unit_tb.sv`, `data_mem_tb.sv`):** Tích hợp cơ chế tự kiểm tra (`self-checking assertions`) cho các trường hợp biên như tràn số có dấu (`signed overflow`), nhớ không dấu (`unsigned carry`), trừ số âm, và khóa ghi khi sai điều kiện.
* **System Integration Test (`top_tb.sv` & `memfile.dat`):** Chạy chương trình mã máy ARM thực tế (vòng lặp tính tổng `1 + 2 + 3 + 4 + 5 = 15`), tích hợp hàm tự động giải mã lệnh ra Transcript và đối chiếu Waveform theo từng chu kỳ xung nhịp.

---

## 4. Cấu trúc thư mục

```text
32bit-ARM-Single-Cycle-CPU/
├── Control_Unit/    # Khối điều khiển (Control_Unit, Decoder, Main_Decoder, ALU_Decoder, Condition_Check, PC_Logic)
├── Datapath/        # Khối xử lý dữ liệu (Datapath, alu, Register_file, Extender, Instruction_Memory, data_mem, top)
├── Testbench/       # Các file testbench kiểm chứng và chương trình mẫu (memfile.dat)
├── docs/            # Sơ đồ kiến trúc, kết quả tổng hợp RTL Viewer và Waveform mô phỏng
└── README.md
