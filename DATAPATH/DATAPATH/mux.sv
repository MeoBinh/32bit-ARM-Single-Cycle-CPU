module mux #(parameter N = 32)(
    input  logic [N-1:0] a,
    input  logic [N-1:0] b,
    input  logic        sel,
    output logic [N-1:0] y
);

    always_comb begin
        y = sel ? b : a;
    end
endmodule
