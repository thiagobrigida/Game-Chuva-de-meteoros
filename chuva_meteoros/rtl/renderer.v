
// Geracao de pixels VGA combinando fundo, sprites e textos
module renderer (
    input  wire        clk,
    input  wire        pix_en,
    input  wire        frame_tick,
    input  wire [9:0]  hcount,
    input  wire [9:0]  vcount,
    input  wire        hsync_in,
    input  wire        vsync_in,
    input  wire        visivel_in,
    // estado do jogo
    input  wire [1:0]  estado,
    input  wire [9:0]  nave_x,
    input  wire        nave_visivel,
    input  wire [7:0]  met_ativo,
    input  wire [7:0]  met_grande,
    input  wire [79:0] met_x_flat,
    input  wire [79:0] met_yb_flat,
    input  wire [15:0] pontos_bcd,
    input  wire [15:0] recorde_bcd,
    input  wire [3:0]  nivel,
    input  wire [1:0]  vidas,
    input  wire        novo_recorde,
    input  wire        modo_acel,
    input  wire        flash,
    input  wire        pronto_reinicio,
    input  wire [9:0]  rolagem,
    input  wire [9:0]  expl_x,
    input  wire [9:0]  expl_yb,
    input  wire        expl_ativa,
    input  wire [1:0]  expl_fase,
    // saidas VGA
    output reg  [3:0]  vga_r,
    output reg  [3:0]  vga_g,
    output reg  [3:0]  vga_b,
    output reg         vga_hs,
    output reg         vga_vs
);
    localparam NAVE_Y = 10'd440;

    // contador de quadros
    reg [5:0] quadros = 6'd0;
    always @(posedge clk) if (frame_tick) quadros <= quadros + 6'd1;
    wire pisca = quadros[5];          // ~0,5 s aceso / ~0,5 s apagado

    //nave
    wire [9:0] nave_dx = hcount - nave_x;
    wire [9:0] nave_dy = vcount - NAVE_Y;
    wire       na_nave = (hcount >= nave_x) && (nave_dx < 10'd32) &&
                         (vcount >= NAVE_Y) && (nave_dy < 10'd32);
    wire [1:0] cor_nave_spr;
    sprite_nave u_nave (.x(nave_dx[4:1]), .y(nave_dy[4:1]), .cor(cor_nave_spr));

    //meteoros
    wire [7:0] met_hit;
    wire [1:0] met_cor [0:7];
    genvar g;
    generate
        for (g = 0; g < 8; g = g + 1) begin : meteoros
            wire [9:0] mx  = met_x_flat [g*10 +: 10];
            wire [9:0] myb = met_yb_flat[g*10 +: 10];
            wire [9:0] vb  = vcount + 10'd32;           
            wire [9:0] dx  = hcount - mx;
            wire [9:0] dy  = vb - myb;
            wire [9:0] tam = met_grande[g] ? 10'd32 : 10'd16;
            wire       dentro = met_ativo[g] && (hcount >= mx) && (dx < tam) &&
                                (vb >= myb) && (dy < tam);
            // meteoros grandes: sprite ampliado 2x; pequenos: tamanho original
            wire [3:0] sx = met_grande[g] ? dx[4:1] : dx[3:0];
            wire [3:0] sy = met_grande[g] ? dy[4:1] : dy[3:0];
            wire [3:0] sx2 = (g % 2 == 1) ? ~sx : sx;
            wire [3:0] sy2 = ((g / 2) % 2 == 1) ? ~sy : sy;
            wire [1:0] c;
            sprite_meteoro u_met (.x(sx2), .y(sy2), .cor(c));
            assign met_hit[g] = dentro && (c != 2'd0);
            assign met_cor[g] = c;
        end
    endgenerate

    //explosao
    wire [9:0] vb_e    = vcount + 10'd32;
    wire [9:0] expl_dx = hcount - expl_x;
    wire [9:0] expl_dy = vb_e - expl_yb;
    wire       na_expl = expl_ativa && (hcount >= expl_x) && (expl_dx < 10'd32) &&
                         (vb_e >= expl_yb) && (expl_dy < 10'd32);
    wire [1:0] cor_expl_spr;
    sprite_explosao u_expl (.x(expl_dx[4:1]), .y(expl_dy[4:1]), .cor(cor_expl_spr));

    reg [1:0] cor_met;
    integer i;
    always @* begin
        cor_met = 2'd0;
        for (i = 7; i >= 0; i = i - 1)
            if (met_hit[i]) cor_met = met_cor[i];
    end

    //estrelas
    wire [9:0] ys = vcount + rolagem;
    wire [6:0] hx = hcount[9:3];
    wire [6:0] hy = ys[9:3];
    wire [6:0] hash = (hx * 7'd37) ^ (hy * 7'd101) ^ {hy[2:0], hx[6:3]};
    wire       estrela = (hash[6:2] == 5'd0) && (hcount[2:0] == hash[1:0] + 3'd2)
                         && (ys[2:0] == 3'd3);
    wire       estrela_forte = hash[1];

    //texto
    wire [7:0] ascii_peq, ascii_grd;
    wire [2:0] cor_peq, cor_grd;
    text_overlay u_txt (
        .h(hcount), .v(vcount), .estado(estado),
        .pontos_bcd(pontos_bcd), .recorde_bcd(recorde_bcd),
        .nivel(nivel), .vidas(vidas), .novo_recorde(novo_recorde),
        .modo_acel(modo_acel), .pisca(pisca), .pronto_reinicio(pronto_reinicio),
        .ascii_peq(ascii_peq), .cor_peq(cor_peq),
        .ascii_grd(ascii_grd), .cor_grd(cor_grd)
    );

// Estagio 1: registra sinais antes de consultar a ROM de fonte
    reg        s1_hs = 1'b1, s1_vs = 1'b1, s1_vis = 1'b0;
    reg [1:0]  s1_nave = 2'd0, s1_met = 2'd0, s1_expl = 2'd0;
    reg        s1_estrela = 1'b0, s1_estrela_forte = 1'b0, s1_barra = 1'b0, s1_linha = 1'b0;
    reg [7:0]  s1_ap = 8'd0, s1_ag = 8'd0;
    reg [2:0]  s1_cp = 3'd0, s1_cg = 3'd0;
    reg [2:0]  s1_fp_lin = 3'd0, s1_fp_col = 3'd0, s1_fg_lin = 3'd0, s1_fg_col = 3'd0;

    always @(posedge clk) if (pix_en) begin
        s1_hs      <= hsync_in;
        s1_vs      <= vsync_in;
        s1_vis     <= visivel_in;
        s1_nave    <= (na_nave && nave_visivel) ? cor_nave_spr : 2'd0;
        s1_met     <= cor_met;
        s1_expl    <= na_expl ? cor_expl_spr : 2'd0;
        s1_estrela <= estrela;
        s1_estrela_forte <= estrela_forte;
        s1_barra   <= (estado != 2'd0) && (vcount < 10'd16);   
        s1_linha   <= (estado != 2'd0) && (vcount == 10'd16);
        s1_ap      <= ascii_peq;  s1_cp <= cor_peq;
        s1_ag      <= ascii_grd;  s1_cg <= cor_grd;
        s1_fp_lin  <= vcount[3:1];  s1_fp_col <= hcount[3:1];   
        s1_fg_lin  <= vcount[4:2];  s1_fg_col <= hcount[4:2];  
    end

    wire [7:0] bits_peq, bits_grd;
    font_rom u_fonte_peq (.ch(s1_ap), .row(s1_fp_lin), .bits(bits_peq));
    font_rom u_fonte_grd (.ch(s1_ag), .row(s1_fg_lin), .bits(bits_grd));
    wire px_peq = bits_peq[3'd7 - s1_fp_col];
    wire px_grd = bits_grd[3'd7 - s1_fg_col];
    wire px_grd_sombra = (s1_fg_col != 3'd0) && bits_grd[3'd7 - s1_fg_col + 3'd1] && !px_grd;

    function [11:0] cor_texto;
        input [2:0] c;
        case (c)
            3'd0: cor_texto = 12'hFFF;   
            3'd1: cor_texto = 12'hFE2;   
            3'd2: cor_texto = 12'h5EF;   
            3'd3: cor_texto = 12'hF44;   
            3'd4: cor_texto = 12'h999;   
            3'd5: cor_texto = 12'h6F6;  
            3'd6: cor_texto = 12'hF82;   
            default: cor_texto = 12'hFFF;
        endcase
    endfunction

// Estagio 2: prioridade das camadas
    reg [11:0] cor;
    always @* begin
        cor = flash ? 12'h400 : 12'h003;
        if (s1_estrela)          cor = s1_estrela_forte ? 12'hFFF : 12'h779;
        case (s1_met)
            2'd1: cor = 12'h532;  
            2'd2: cor = 12'h965;  
            2'd3: cor = 12'h421;
            default: ;
        endcase
        case (s1_nave)
            2'd1: cor = 12'hCCD;                       
            2'd2: cor = 12'h3CF;                       
            2'd3: cor = quadros[2] ? 12'hF80 : 12'hFF0;  
            default: ;
        endcase
        if (s1_expl != 2'd0)
            case ({expl_fase, s1_expl})
                4'b00_01: cor = 12'hF80;  4'b00_10: cor = 12'hFD0;  4'b00_11: cor = 12'hFFF;
                4'b01_01: cor = 12'hF40;  4'b01_10: cor = 12'hF80;  4'b01_11: cor = 12'hFF4;
                4'b10_01: cor = 12'hA20;  4'b10_10: cor = 12'hF40;  4'b10_11: cor = 12'hF90;
                default:  cor = (s1_expl == 2'd3) ? 12'hF40 : (s1_expl == 2'd2) ? 12'hA20 : 12'h600;
            endcase
        if (s1_barra)            cor = 12'h114;
        if (s1_linha)            cor = 12'h46A;
        if (px_grd_sombra)       cor = 12'h000;
        if (px_grd)              cor = cor_texto(s1_cg);
        if (px_peq && s1_ap != 8'd0) cor = cor_texto(s1_cp);
        if (!s1_vis)             cor = 12'h000;       
    end

    always @(posedge clk) if (pix_en) begin
        vga_r  <= cor[11:8];
        vga_g  <= cor[7:4];
        vga_b  <= cor[3:0];
        vga_hs <= s1_hs;
        vga_vs <= s1_vs;
    end
endmodule
