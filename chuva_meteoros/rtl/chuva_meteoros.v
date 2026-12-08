
// Modulo top-level do jogo Chuva de Meteoros (DE10-Lite)
module chuva_meteoros (
    input  wire        MAX10_CLK1_50,
    input  wire [1:0]  KEY,      // ativo em 0     
    input  wire [9:0]  SW,
    output wire [9:0]  LEDR,
    output wire [7:0]  HEX0, HEX1, HEX2, HEX3, HEX4, HEX5,
    output wire [3:0]  VGA_R, VGA_G, VGA_B,
    output wire        VGA_HS, VGA_VS,
    output wire        GSENSOR_CS_N,
    output wire        GSENSOR_SCLK,
    output wire        GSENSOR_SDI,    
    input  wire        GSENSOR_SDO    
);
    wire clk = MAX10_CLK1_50;

// Reset automatico ao ligar ou com SW9 levantada
    reg [3:0] por = 4'd0;
    always @(posedge clk) if (por != 4'hF) por <= por + 4'd1;
    wire sw9;
    debounce u_db_rst (.clk(clk), .entrada(SW[9]), .saida(sw9));
    wire rst = (por != 4'hF) || sw9;

// Filtro debounce nos botoes e na chave de pausa
    wire k0, k1, sw_pausa;
    debounce u_db_k0 (.clk(clk), .entrada(~KEY[0]), .saida(k0));
    debounce u_db_k1 (.clk(clk), .entrada(~KEY[1]), .saida(k1));
    debounce u_db_sw2(.clk(clk), .entrada(SW[2]),   .saida(sw_pausa));

// Pulso de 1 ciclo quando aperta KEY0 ou KEY1 para iniciar
    reg k0_ant = 1'b0, k1_ant = 1'b0;
    always @(posedge clk) begin k0_ant <= k0; k1_ant <= k1; end
    wire btn_inicio = (k0 && !k0_ant) || (k1 && !k1_ant);

    wire signed [15:0] acel_x, acel_y;
    wire               acel_ok;
    adxl345_spi u_acel (
        .clk(clk), .rst(rst),
        .spi_cs_n(GSENSOR_CS_N), .spi_sclk(GSENSOR_SCLK),
        .spi_mosi(GSENSOR_SDI),  .spi_miso(GSENSOR_SDO),
        .acel_x(acel_x), .acel_y(acel_y), .pronto(acel_ok)
    );
    wire signed [15:0] acel_eixo = SW[1] ? acel_y : acel_x;
    wire signed [15:0] acel_lat  = SW[5] ? acel_eixo : -acel_eixo;

// Gerador aleatorio
    wire [15:0] rnd;
    lfsr16 u_lfsr (.clk(clk), .rst(rst), .q(rnd));

    wire       pix_en, hsync, vsync, visivel, frame_tick;
    wire [9:0] hcount, vcount;
    vga_sync u_vga (
        .clk(clk), .rst(rst), .pix_en(pix_en),
        .hcount(hcount), .vcount(vcount),
        .hsync(hsync), .vsync(vsync), .visivel(visivel),
        .frame_tick(frame_tick)
    );

    //logica do jogo
    wire [1:0]  estado, vidas;
    wire [9:0]  nave_x, rolagem;
    wire [7:0]  met_ativo, met_grande;
    wire [79:0] met_x_flat, met_yb_flat;
    wire [15:0] pontos_bcd, recorde_bcd;
    wire [3:0]  nivel;
    wire        nave_visivel, flash, novo_recorde, pronto_reinicio;
    wire [9:0]  expl_x, expl_yb;
    wire        expl_ativa;
    wire [1:0]  expl_fase;

    game_logic u_jogo (
        .clk(clk), .rst(rst), .frame_tick(frame_tick), .rnd(rnd),
        .btn_esq(SW[6] ? k0 : k1), .btn_dir(SW[6] ? k1 : k0), .btn_inicio(btn_inicio),
        .sw_pausa(sw_pausa), .modo_acel(SW[0]),
        .acel(acel_ok ? acel_lat : 16'sd0), .dificuldade(SW[4:3]),
        .estado(estado), .nave_x(nave_x),
        .met_ativo(met_ativo), .met_grande(met_grande),
        .met_x_flat(met_x_flat), .met_yb_flat(met_yb_flat),
        .pontos_bcd(pontos_bcd), .recorde_bcd(recorde_bcd),
        .nivel(nivel), .vidas(vidas),
        .nave_visivel(nave_visivel), .flash(flash),
        .novo_recorde(novo_recorde), .rolagem(rolagem),
        .pronto_reinicio(pronto_reinicio),
        .expl_x(expl_x), .expl_yb(expl_yb), .expl_ativa(expl_ativa), .expl_fase(expl_fase)
    );

    //desenho da tela
    renderer u_tela (
        .clk(clk), .pix_en(pix_en), .frame_tick(frame_tick),
        .hcount(hcount), .vcount(vcount),
        .hsync_in(hsync), .vsync_in(vsync), .visivel_in(visivel),
        .estado(estado), .nave_x(nave_x), .nave_visivel(nave_visivel),
        .met_ativo(met_ativo), .met_grande(met_grande),
        .met_x_flat(met_x_flat), .met_yb_flat(met_yb_flat),
        .pontos_bcd(pontos_bcd), .recorde_bcd(recorde_bcd),
        .nivel(nivel), .vidas(vidas), .novo_recorde(novo_recorde),
        .modo_acel(SW[0]), .flash(flash), .pronto_reinicio(pronto_reinicio),
        .rolagem(rolagem),
        .expl_x(expl_x), .expl_yb(expl_yb), .expl_ativa(expl_ativa), .expl_fase(expl_fase),
        .vga_r(VGA_R), .vga_g(VGA_G), .vga_b(VGA_B),
        .vga_hs(VGA_HS), .vga_vs(VGA_VS)
    );

// Displays de 7 segmentos: HEX3..0 = pontos, HEX5..4 = L + nivel
    hex7seg u_h0 (.valor(pontos_bcd[3:0]),   .seg(HEX0));
    hex7seg u_h1 (.valor(pontos_bcd[7:4]),   .seg(HEX1));
    hex7seg u_h2 (.valor(pontos_bcd[11:8]),  .seg(HEX2));
    hex7seg u_h3 (.valor(pontos_bcd[15:12]), .seg(HEX3));
    hex7seg u_h4 (.valor(nivel + 4'd1),      .seg(HEX4));
    hex7seg u_h5 (.valor(4'd10),             .seg(HEX5));  

    assign LEDR[2:0] = (vidas == 2'd3) ? 3'b111 :
                       (vidas == 2'd2) ? 3'b011 :
                       (vidas == 2'd1) ? 3'b001 : 3'b000;
    wire signed [15:0] a = acel_lat;
    assign LEDR[9:3] = !acel_ok        ? 7'b0000000 :
                       (a < -16'sd150) ? 7'b1000000 :
                       (a < -16'sd90)  ? 7'b0100000 :
                       (a < -16'sd30)  ? 7'b0010000 :
                       (a <= 16'sd30)  ? 7'b0001000 :
                       (a <= 16'sd90)  ? 7'b0000100 :
                       (a <= 16'sd150) ? 7'b0000010 : 7'b0000001;
endmodule
