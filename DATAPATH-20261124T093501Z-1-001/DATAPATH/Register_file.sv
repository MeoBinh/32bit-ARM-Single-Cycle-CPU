module Register_file(
    input  logic        clk,
    input  logic        WE3,          // Write enable
    input  logic [3:0] A1,           // Read address 1 (Rn)
    input  logic [3:0] A2,           // Read address 2 (Rm)
    input  logic [3:0] A3,           // Write address (Rd)
    input  logic [31:0] R15,          // PC + 8 (from datapath)
    input  logic [31:0] WD3,          // Write data
    output logic [31:0] RD1,          // Read data 1
    output logic [31:0] RD2           // Read data 2
);

    logic [31:0] rf[0:15];
    integer i;

    assign RD1 = (A1 == 4'd15) ? R15 : rf[A1];
    assign RD2 = (A2 == 4'd15) ? R15 : rf[A2];


    always @(posedge clk) begin
        if (WE3 && (A3 != 4'd15)) begin    
            rf[A3] <= WD3;
        end
    end
    initial begin
        for (i = 0; i < 16; i = i + 1)
            rf[i] = 32'b0;
    end

endmodule
