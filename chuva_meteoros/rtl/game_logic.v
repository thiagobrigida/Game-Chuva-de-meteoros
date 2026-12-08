
// Logica principal do jogo: FSM, movimentacao, colisoes, niveis e pontuacao BCD
module game_logic (
    input  wire               clk,
    input  wire               rst,
    input  wire               frame_tick,
    input  wire [15:0]        rnd,         
    input  wire               btn_esq, 
    input  wire               btn_dir,
    input  wire               btn_inicio,  
    input  wire               sw_pausa,
    input  wire               modo_acel,   
    input  wire signed [15:0] acel,       
    input  wire [1:0]         dificuldade, 

    output reg  [1:0]         estado,
    output reg  [9:0]         nave_x,
    output reg  [7:0]         met_ativo,
    output reg  [7:0]         met_grande,
    output wire [79:0]        met_x_flat,  
    output wire [79:0]        met_yb_flat, 
    output reg  [15:0]        pontos_bcd,   
    output reg  [15:0]        recorde_bcd,
    output reg  [3:0]         nivel,       
    output reg  [1:0]         vidas,
    output wire               nave_visivel,
    output wire               flash,       
    output reg                novo_recorde,
    output reg  [9:0]         rolagem,      
    output wire               pronto_reinicio, 
    output reg  [9:0]         expl_x,      
    output reg  [9:0]         expl_yb,
    output wire               expl_ativa,
    output wire [1:0]         expl_fase   
);
    //estados
    localparam INICIO = 2'd0, JOGANDO = 2'd1, PAUSA = 2'd2, FIM = 2'd3;

// Limites da tela
    localparam NAVE_Y    = 10'd440;  
    localparam X_MAX     = 10'd608;   
    localparam YB_FORA   = 10'd512;  
    localparam VIDAS_INI = 2'd3;
    localparam X_INICIAL = 10'd304;   

// Registradores dos 8 meteoros
    reg [9:0] met_x  [0:7];
    reg [9:0] met_yb [0:7];
    reg [2:0] met_vel[0:7];          

    genvar g;
    generate
        for (g = 0; g < 8; g = g + 1) begin : achata
            assign met_x_flat [g*10 +: 10] = met_x[g];
            assign met_yb_flat[g*10 +: 10] = met_yb[g];
        end
    endgenerate

    reg [6:0]  invencivel;   
    reg [3:0]  cont_flash;
    reg [5:0]  cont_spawn;  
    reg [4:0]  cont_nivel;
    reg [6:0]  cont_fim;
    reg [4:0]  cont_expl;

    assign nave_visivel    = (estado != FIM) && ((invencivel == 7'd0) || invencivel[2]);
    assign flash           = (cont_flash != 4'd0);
    assign pronto_reinicio = (cont_fim == 7'd0);
    assign expl_ativa      = (cont_expl != 5'd0);
    assign expl_fase       = 2'd3 - cont_expl[4:3];

    function [15:0] bcd_soma;
        input [15:0] b;
        input [3:0]  n;
        reg   [4:0]  d0;
        reg   [3:0]  d1, d2, d3;
        reg          c1, c2, c3, c4;
        begin
            d0 = {1'b0, b[3:0]} + {1'b0, n};
            c1 = (d0 > 5'd9);
            if (c1) d0 = d0 - 5'd10;
            d1 = b[7:4];   c2 = c1 && (d1 == 4'd9); d1 = c1 ? (c2 ? 4'd0 : d1 + 4'd1) : d1;
            d2 = b[11:8];  c3 = c2 && (d2 == 4'd9); d2 = c2 ? (c3 ? 4'd0 : d2 + 4'd1) : d2;
            d3 = b[15:12]; c4 = c3 && (d3 == 4'd9); d3 = c3 ? (c4 ? 4'd0 : d3 + 4'd1) : d3;
            bcd_soma = c4 ? 16'h9999 : {d3, d2, d1, d0[3:0]};
        end
    endfunction

    //movimento da nave
    wire signed [15:0] acel_v     = acel >>> 4;                
    wire               zona_morta = (acel > -16'sd24) && (acel < 16'sd24);
    wire signed [15:0] vel_lim    = (acel_v >  16'sd12) ?  16'sd12 :
                                    (acel_v < -16'sd12) ? -16'sd12 : acel_v;
    wire signed [15:0] vel_nave   = !modo_acel ?
                                      ((btn_dir && !btn_esq) ?  16'sd5 : 
                                       (btn_esq && !btn_dir) ? -16'sd5 : 16'sd0)
                                    : (zona_morta ? 16'sd0 : vel_lim);
    wire signed [15:0] x_prox     = $signed({6'd0, nave_x}) + vel_nave;
    wire [9:0] nave_x_prox = (x_prox < 16'sd0) ? 10'd0 :
                             (x_prox > $signed({6'd0, X_MAX})) ? X_MAX : x_prox[9:0];

// Deteccao de colisao
    reg [7:0] colide;
    reg [9:0] tam;
    integer i;
    always @* begin
        for (i = 0; i < 8; i = i + 1) begin
            tam = met_grande[i] ? 10'd32 : 10'd16;
            colide[i] = met_ativo[i]
               
                && (met_x[i] + 10'd3       < nave_x + 10'd26)
                && (met_x[i] + tam - 10'd3 > nave_x + 10'd6)
                && (met_yb[i] + 10'd3       < NAVE_Y + 10'd60)
                && (met_yb[i] + tam - 10'd3 > NAVE_Y + 10'd36);
        end
    end

// Encontra o primeiro slot livre para criar novo meteoro
    reg [2:0] livre;
    reg       tem_livre;
    always @* begin
        tem_livre = 1'b0;
        livre     = 3'd0;
        for (i = 7; i >= 0; i = i - 1)
            if (!met_ativo[i]) begin
                tem_livre = 1'b1;
                livre     = i[2:0];
            end
    end

    reg [7:0] sai;
    always @* begin
        for (i = 0; i < 8; i = i + 1)
            sai[i] = met_ativo[i] && (met_yb[i] + {7'd0, met_vel[i]} >= YB_FORA);
    end

    reg [7:0] colide_r, sai_r;
    reg [2:0] livre_r;
    reg       tem_livre_r;
    reg [9:0] nave_x_prox_r;
    reg [2:0] inicio_hist;   
    always @(posedge clk) begin
        colide_r      <= colide;
        sai_r         <= sai;
        livre_r       <= livre;
        tem_livre_r   <= tem_livre;
        nave_x_prox_r <= nave_x_prox;
        inicio_hist   <= {inicio_hist[1:0], btn_inicio};
    end

    reg [2:0] qual_colide;
    reg [3:0] saindo;
    always @* begin
        qual_colide = 3'd0;
        saindo      = 4'd0;
        for (i = 7; i >= 0; i = i - 1) begin
            if (colide_r[i]) qual_colide = i[2:0];
            if (sai_r[i] && !colide_r[i]) saindo = saindo + 4'd1;
        end
    end
    reg [2:0] qual_colide_r;
    reg [3:0] saindo_r;
    always @(posedge clk) begin
        qual_colide_r <= qual_colide;
        saindo_r      <= saindo;
    end

    //sorteios para novos meteoros
    wire [5:0] intervalo = 6'd42 - {nivel, 2'b00};
    wire [9:0] x_aleat   = {1'b0, rnd[8:0]} + {3'd0, rnd[15:14], 5'd0};
    wire [2:0] extra     = (rnd[11:10] == 2'd3) ? 3'd1 : {1'b0, rnd[11:10]};
    wire [3:0] vel_bruta = 4'd1 + {1'b0, nivel[3:1]} + {1'b0, extra}
                           - ((rnd[13] && nivel != 4'd0) ? 4'd1 : 4'd0);
    wire [2:0] vel_aleat = (vel_bruta == 4'd0) ? 3'd1 :
                           (vel_bruta > 4'd7)  ? 3'd7 : vel_bruta[2:0];

    // PARTE SEQUENCIAL
    wire       atingido = (|colide_r) && (invencivel == 7'd0);
    wire [15:0] pontos_novo = bcd_soma(pontos_bcd, saindo_r);
    wire [4:0]  niv_soma    = cont_nivel + {1'b0, saindo_r};
    integer k;

    always @(posedge clk) begin
        if (rst) begin
            estado       <= INICIO;
            nave_x       <= X_INICIAL;
            met_ativo    <= 8'd0;
            met_grande   <= 8'd0;
            pontos_bcd   <= 16'h0000;
            recorde_bcd  <= 16'h0000;
            nivel        <= 4'd0;
            vidas        <= VIDAS_INI;
            invencivel   <= 7'd0;
            cont_flash   <= 4'd0;
            cont_spawn   <= 6'd0;
            cont_nivel   <= 5'd0;
            cont_fim     <= 7'd0;
            cont_expl    <= 5'd0;
            expl_x       <= 10'd0;
            expl_yb      <= 10'd0;
            novo_recorde <= 1'b0;
            rolagem      <= 10'd0;
            for (k = 0; k < 8; k = k + 1) begin
                met_x[k]   <= 10'd0;
                met_yb[k]  <= 10'd0;
                met_vel[k] <= 3'd1;
            end
        end else if ((estado == INICIO || (estado == FIM && pronto_reinicio)) && btn_inicio) begin
            //nova partida
            estado       <= JOGANDO;
            nave_x       <= X_INICIAL;
            met_ativo    <= 8'd0;
            pontos_bcd   <= 16'h0000;
            nivel        <= {1'b0, dificuldade, 1'b0};
            vidas        <= VIDAS_INI;
            invencivel   <= 7'd0;
            cont_flash   <= 4'd0;
            cont_spawn   <= 6'd0;
            cont_nivel   <= 5'd0;
            cont_expl    <= 5'd0;
            novo_recorde <= 1'b0;
        end else if (frame_tick && inicio_hist == 3'b000) begin
            if (estado != PAUSA) begin
                rolagem <= rolagem - ((estado == JOGANDO) ? 10'd3 : 10'd1);
                if (cont_expl != 5'd0) cont_expl <= cont_expl - 5'd1;
            end
            if (cont_flash != 4'd0) cont_flash <= cont_flash - 4'd1;
            if (cont_fim   != 7'd0) cont_fim   <= cont_fim - 7'd1;

            case (estado)
                PAUSA: if (!sw_pausa) estado <= JOGANDO;

                JOGANDO: if (sw_pausa) estado <= PAUSA; else begin
                    nave_x <= nave_x_prox_r;
                    if (invencivel != 7'd0) invencivel <= invencivel - 7'd1;

// Move meteoros e desativa quem saiu ou bateu
                    for (k = 0; k < 8; k = k + 1) begin
                        if (met_ativo[k]) begin
                            met_yb[k] <= met_yb[k] + {7'd0, met_vel[k]};
                            if (sai_r[k] || (colide_r[k] && invencivel == 7'd0))
                                met_ativo[k] <= 1'b0;
                        end
                    end
// Atualiza pontos e sobe de nivel a cada 15 pontos
                    pontos_bcd <= pontos_novo;
                    if (niv_soma >= 5'd15) begin
                        cont_nivel <= niv_soma - 5'd15;
                        if (nivel != 4'd8) nivel <= nivel + 4'd1;
                    end else
                        cont_nivel <= niv_soma;

                    if (cont_spawn >= intervalo) begin
                        cont_spawn <= 6'd0;
                        if (tem_livre_r) begin
                            met_ativo[livre_r]  <= 1'b1;
                            met_x[livre_r]      <= x_aleat;
                            met_yb[livre_r]     <= 10'd0;
                            met_grande[livre_r] <= rnd[13];
                            met_vel[livre_r]    <= vel_aleat;
                        end
                    end else
                        cont_spawn <= cont_spawn + 6'd1;

// Trata colisao
                    if (atingido) begin
                        cont_flash <= 4'd12;
                        cont_expl  <= 5'd31;
                        if (met_grande[qual_colide_r] || met_x[qual_colide_r] < 10'd8)
                            expl_x <= met_x[qual_colide_r];
                        else
                            expl_x <= met_x[qual_colide_r] - 10'd8;
                        expl_yb    <= met_yb[qual_colide_r]
                                      - (met_grande[qual_colide_r] ? 10'd0 : 10'd8);
                        if (vidas == 2'd1) begin
                            vidas    <= 2'd0;
                            estado   <= FIM;
                            cont_fim <= 7'd90;               
                            // numeros BCD podem ser comparados como binarios
                            if (pontos_novo > recorde_bcd) begin
                                recorde_bcd  <= pontos_novo;
                                novo_recorde <= 1'b1;
                            end
                        end else begin
                            vidas      <= vidas - 2'd1;
                            invencivel <= 7'd120;              
                        end
                    end
                end

                default: ;
            endcase
        end
    end
endmodule
