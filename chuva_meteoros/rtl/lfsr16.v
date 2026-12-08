
// Gerador pseudoaleatorio LFSR de 16 bits
module lfsr16 (
    input  wire        clk,
    input  wire        rst,
    output reg  [15:0] q
);
    always @(posedge clk) begin
        if (rst)
            q <= 16'hACE1;                   
        else
            q <= {1'b0, q[15:1]} ^ (q[0] ? 16'hB400 : 16'h0000);
    end
endmodule
