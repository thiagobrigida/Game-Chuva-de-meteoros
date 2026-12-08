// Mapeamento dos textos e placares na tela
module text_overlay (
    input  wire [9:0]  h,
    input  wire [9:0]  v,
    input  wire [1:0]  estado,
    input  wire [15:0] pontos_bcd,
    input  wire [15:0] recorde_bcd,
    input  wire [3:0]  nivel,
    input  wire [1:0]  vidas,
    input  wire        novo_recorde,
    input  wire        modo_acel,
    input  wire        pisca,
    input  wire        pronto_reinicio,
    output wire [7:0]  ascii_peq,
    output reg  [2:0]  cor_peq,
    output wire [7:0]  ascii_grd,
    output reg  [2:0]  cor_grd
);
    wire [5:0] col_peq = h[9:4];
    wire [4:0] lin_peq = v[8:4];
    wire [5:0] col_grd = {1'b0, h[9:5]};
    wire [4:0] lin_grd = {1'b0, v[8:5]};

    reg [7:0] ch_peq, ch_grd;

    // Strings em ASCII
    localparam [279:0] T_PEQ_0 = 280'h44455356494520444F53204D4554454F524F5320515545204341454D20444F20434555; 
    localparam [255:0] T_PEQ_1 = 256'h415045525445204B455930204F55204B455931205041524120434F4D45434152; 
    localparam [175:0] T_PEQ_2 = 176'h434F4E54524F4C4520415455414C3A20424F544F4553; 
    localparam [223:0] T_PEQ_3 = 224'h434F4E54524F4C4520415455414C3A204143454C45524F4D4554524F; 
    localparam [263:0] T_PEQ_4 = 264'h5357302020303D424F544F45532020313D494E434C494E4152204120504C414341; 
    localparam [263:0] T_PEQ_5 = 264'h535731204549584F20205357352053454E5449444F202053573620424F544F4553; 
    localparam [279:0] T_PEQ_6 = 280'h535732205041555341202053573420535733204E4956454C2020535739205245534554; 
    localparam [95:0] T_PEQ_7 = 96'h5245434F5244452005060708; 
    localparam [87:0] T_PEQ_8 = 88'h504F4E544F532001020304; 
    localparam [55:0] T_PEQ_9 = 56'h4E4956454C2009;
    localparam [55:0] T_PEQ_10 = 56'h5649444153200A;
    localparam [199:0] T_PEQ_11 = 200'h41424149584520535732205041524120434F4E54494E554152;
    localparam [87:0] T_PEQ_12 = 88'h504F4E544F532001020304;
    localparam [103:0] T_PEQ_13 = 104'h4E4F564F205245434F52444521;
    localparam [95:0] T_PEQ_14 = 96'h5245434F5244452005060708; 
    localparam [239:0] T_PEQ_15 = 240'h415045525445204B455930204F55204B4559312050415241204A4F474152; 
    localparam [63:0] T_GRD_0 = 64'h4348555641204445; 
    localparam [63:0] T_GRD_1 = 64'h4D4554454F524F53;
    localparam [39:0] T_GRD_2 = 40'h5041555341;
    localparam [87:0] T_GRD_3 = 88'h46494D204445204A4F474F;

    // Selecao de texto pequeno
    always @* begin
        ch_peq  = 8'd0;
        cor_peq = 3'd0;
        if ((estado == 2'd0) && lin_peq == 5'd9 && col_peq >= 6'd2 && col_peq < 6'd37) begin
            ch_peq  = T_PEQ_0[8*(34 - (col_peq - 6'd2)) +: 8];
            cor_peq = 3'd0;
        end
        if ((estado == 2'd0) && (pisca) && lin_peq == 5'd12 && col_peq >= 6'd4 && col_peq < 6'd36) begin
            ch_peq  = T_PEQ_1[8*(31 - (col_peq - 6'd4)) +: 8];
            cor_peq = 3'd2;
        end
        if ((estado == 2'd0) && (!modo_acel) && lin_peq == 5'd15 && col_peq >= 6'd9 && col_peq < 6'd31) begin
            ch_peq  = T_PEQ_2[8*(21 - (col_peq - 6'd9)) +: 8];
            cor_peq = 3'd5;
        end
        if ((estado == 2'd0) && (modo_acel) && lin_peq == 5'd15 && col_peq >= 6'd6 && col_peq < 6'd34) begin
            ch_peq  = T_PEQ_3[8*(27 - (col_peq - 6'd6)) +: 8];
            cor_peq = 3'd5;
        end
        if ((estado == 2'd0) && lin_peq == 5'd17 && col_peq >= 6'd3 && col_peq < 6'd36) begin
            ch_peq  = T_PEQ_4[8*(32 - (col_peq - 6'd3)) +: 8];
            cor_peq = 3'd4;
        end
        if ((estado == 2'd0) && lin_peq == 5'd19 && col_peq >= 6'd3 && col_peq < 6'd36) begin
            ch_peq  = T_PEQ_5[8*(32 - (col_peq - 6'd3)) +: 8];
            cor_peq = 3'd4;
        end
        if ((estado == 2'd0) && lin_peq == 5'd21 && col_peq >= 6'd2 && col_peq < 6'd37) begin
            ch_peq  = T_PEQ_6[8*(34 - (col_peq - 6'd2)) +: 8];
            cor_peq = 3'd4;
        end
        if ((estado == 2'd0) && lin_peq == 5'd24 && col_peq >= 6'd14 && col_peq < 6'd26) begin
            ch_peq  = T_PEQ_7[8*(11 - (col_peq - 6'd14)) +: 8];
            cor_peq = 3'd1;
        end
        if ((estado == 2'd1 || estado == 2'd2 || estado == 2'd3) && lin_peq == 5'd0 && col_peq >= 6'd1 && col_peq < 6'd12) begin
            ch_peq  = T_PEQ_8[8*(10 - (col_peq - 6'd1)) +: 8];
            cor_peq = 3'd0;
        end
        if ((estado == 2'd1 || estado == 2'd2 || estado == 2'd3) && lin_peq == 5'd0 && col_peq >= 6'd16 && col_peq < 6'd23) begin
            ch_peq  = T_PEQ_9[8*(6 - (col_peq - 6'd16)) +: 8];
            cor_peq = 3'd1;
        end
        if ((estado == 2'd1 || estado == 2'd2 || estado == 2'd3) && lin_peq == 5'd0 && col_peq >= 6'd31 && col_peq < 6'd38) begin
            ch_peq  = T_PEQ_10[8*(6 - (col_peq - 6'd31)) +: 8];
            cor_peq = 3'd3;
        end
        if ((estado == 2'd2) && lin_peq == 5'd15 && col_peq >= 6'd7 && col_peq < 6'd32) begin
            ch_peq  = T_PEQ_11[8*(24 - (col_peq - 6'd7)) +: 8];
            cor_peq = 3'd2;
        end
        if ((estado == 2'd3) && lin_peq == 5'd13 && col_peq >= 6'd14 && col_peq < 6'd25) begin
            ch_peq  = T_PEQ_12[8*(10 - (col_peq - 6'd14)) +: 8];
            cor_peq = 3'd0;
        end
        if ((estado == 2'd3) && (novo_recorde && pisca) && lin_peq == 5'd15 && col_peq >= 6'd13 && col_peq < 6'd26) begin
            ch_peq  = T_PEQ_13[8*(12 - (col_peq - 6'd13)) +: 8];
            cor_peq = 3'd1;
        end
        if ((estado == 2'd3) && (!novo_recorde) && lin_peq == 5'd15 && col_peq >= 6'd14 && col_peq < 6'd26) begin
            ch_peq  = T_PEQ_14[8*(11 - (col_peq - 6'd14)) +: 8];
            cor_peq = 3'd4;
        end
        if ((estado == 2'd3) && (pronto_reinicio && pisca) && lin_peq == 5'd20 && col_peq >= 6'd5 && col_peq < 6'd35) begin
            ch_peq  = T_PEQ_15[8*(29 - (col_peq - 6'd5)) +: 8];
            cor_peq = 3'd2;
        end
    end

    // Selecao de titulos grandes
    always @* begin
        ch_grd  = 8'd0;
        cor_grd = 3'd0;
        if ((estado == 2'd0) && lin_grd == 5'd2 && col_grd >= 6'd6 && col_grd < 6'd14) begin
            ch_grd  = T_GRD_0[8*(7 - (col_grd - 6'd6)) +: 8];
            cor_grd = 3'd6;
        end
        if ((estado == 2'd0) && lin_grd == 5'd3 && col_grd >= 6'd6 && col_grd < 6'd14) begin
            ch_grd  = T_GRD_1[8*(7 - (col_grd - 6'd6)) +: 8];
            cor_grd = 3'd1;
        end
        if ((estado == 2'd2) && lin_grd == 5'd5 && col_grd >= 6'd7 && col_grd < 6'd12) begin
            ch_grd  = T_GRD_2[8*(4 - (col_grd - 6'd7)) +: 8];
            cor_grd = 3'd0;
        end
        if ((estado == 2'd3) && lin_grd == 5'd5 && col_grd >= 6'd4 && col_grd < 6'd15) begin
            ch_grd  = T_GRD_3[8*(10 - (col_grd - 6'd4)) +: 8];
            cor_grd = 3'd3;
        end
    end

    // Converte digitos BCD para ASCII
    function [7:0] subst;
        input [7:0] c;
        begin
            case (c)
                8'h01: subst = 8'h30 + {4'd0, pontos_bcd[15:12]};
                8'h02: subst = 8'h30 + {4'd0, pontos_bcd[11:8]};
                8'h03: subst = 8'h30 + {4'd0, pontos_bcd[7:4]};
                8'h04: subst = 8'h30 + {4'd0, pontos_bcd[3:0]};
                8'h05: subst = 8'h30 + {4'd0, recorde_bcd[15:12]};
                8'h06: subst = 8'h30 + {4'd0, recorde_bcd[11:8]};
                8'h07: subst = 8'h30 + {4'd0, recorde_bcd[7:4]};
                8'h08: subst = 8'h30 + {4'd0, recorde_bcd[3:0]};
                8'h09: subst = 8'h31 + {4'd0, nivel};       
                8'h0A: subst = 8'h30 + {6'd0, vidas};
                default: subst = c;
            endcase
        end
    endfunction

    assign ascii_peq = subst(ch_peq);
    assign ascii_grd = ch_grd;
endmodule
