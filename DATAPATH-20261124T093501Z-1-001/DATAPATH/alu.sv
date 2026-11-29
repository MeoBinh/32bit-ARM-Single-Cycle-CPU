module alu (
    input  logic [31:0] A,
    input  logic [31:0] B,
    input  logic [1:0] ALUControl,
    output logic [31:0] Result,
    output logic        N,    
    output logic        Z,    
    output logic        C,    
    output logic        V    
);
     logic [32:0] temp;

  always @(*) begin
   case( ALUControl)
    2'b00: begin
     temp = {1'b0, A} + {1'b0, B};
     Result = A+B;
    end
    2'b01: begin
     temp = {1'b0, A} - {1'b0, B};            
     Result = A-B;
    end
    2'b10: begin
     Result = A & B;          
    end
    2'b11: begin
     Result = A | B;									
    end
   endcase
    // A-B sets temp[32] on borrow; ARM C is the complement for SUB.
    // For ADD, ALUControl[0] is zero and the carry-out is used unchanged.
    C = ~ALUControl[1] & (temp[32] ^ ALUControl[0]);               //+ALC[0] = 0  - =1
    V =  ~(A[31]^B[31]^ALUControl[0]) & (A[31]^Result[31])&~ALUControl[1];
    N =  Result[31];
    Z = (Result==0);
  end
endmodule
