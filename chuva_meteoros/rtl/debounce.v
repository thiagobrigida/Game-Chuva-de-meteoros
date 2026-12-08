
// Sincronizador e filtro debounce para botoes e chaves
module debounce #(
    parameter N = 20
) (
    input  wire clk,
    input  wire entrada,
    output reg  saida
);
    reg s0 = 1'b0, s1 = 1'b0;
    reg [N-1:0] cont = {N{1'b0}};

    initial saida = 1'b0;

    always @(posedge clk) begin
        s0 <= entrada;
        s1 <= s0;
        if (s1 == saida)
            cont <= {N{1'b0}};
        else begin
            cont <= cont + 1'b1;
            if (&cont) saida <= s1;
        end
    end
endmodule
