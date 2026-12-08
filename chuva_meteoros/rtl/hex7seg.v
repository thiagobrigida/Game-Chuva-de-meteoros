// Decodificador BCD/caracteres para display de 7 segmentos (ativo em nivel baixo)
module hex7seg (
    input  wire [3:0] valor,
    output reg  [7:0] seg
);
    always @* begin
        case (valor)        
            4'd0:  seg = 8'b11000000;
            4'd1:  seg = 8'b11111001;
            4'd2:  seg = 8'b10100100;
            4'd3:  seg = 8'b10110000;
            4'd4:  seg = 8'b10011001;
            4'd5:  seg = 8'b10010010;
            4'd6:  seg = 8'b10000010;
            4'd7:  seg = 8'b11111000;
            4'd8:  seg = 8'b10000000;
            4'd9:  seg = 8'b10010000;
            4'd10: seg = 8'b11000111;  
            4'd11: seg = 8'b10001100;  
            4'd12: seg = 8'b10111111;  
            default: seg = 8'b11111111; 
        endcase
    end
endmodule
