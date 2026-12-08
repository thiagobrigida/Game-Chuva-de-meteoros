
// Testbench principal do jogo
`timescale 1ns/1ps
module tb_chuva_meteoros;
    reg clk = 0;
    always #10 clk = ~clk;

    reg  [1:0] KEY = 2'b11;
    reg  [9:0] SW  = 10'd0;
    wire [9:0] LEDR;
    wire [7:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
    wire [3:0] VGA_R, VGA_G, VGA_B;
    wire VGA_HS, VGA_VS;
    wire CS_N, SCLK, MOSI;
    reg  MISO = 1'b0;

    chuva_meteoros dut (
        .MAX10_CLK1_50(clk), .KEY(KEY), .SW(SW), .LEDR(LEDR),
        .HEX0(HEX0), .HEX1(HEX1), .HEX2(HEX2), .HEX3(HEX3), .HEX4(HEX4), .HEX5(HEX5),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),
        .GSENSOR_CS_N(CS_N), .GSENSOR_SCLK(SCLK), .GSENSOR_SDI(MOSI), .GSENSOR_SDO(MISO)
    );

// Simulacao simples do acelerometro
    reg signed [15:0] sens_x = 16'sd0, sens_y = 16'sd0;
    reg [7:0]  regs [0:63];
    reg [7:0]  cmd, dado_in, dado_out;
    reg [5:0]  endereco;
    integer    nbit;
    integer    escritas = 0, leituras = 0;
    always @(negedge CS_N) begin nbit = 0; end
    always @(posedge SCLK) if (!CS_N) begin
        if (nbit < 8) cmd = {cmd[6:0], MOSI};
        else          dado_in = {dado_in[6:0], MOSI};
        nbit = nbit + 1;
        if (nbit == 8) begin
            endereco = cmd[5:0];
            regs[6'h32] = sens_x[7:0];  regs[6'h33] = sens_x[15:8];
            regs[6'h34] = sens_y[7:0];  regs[6'h35] = sens_y[15:8];
            dado_out = regs[endereco];
            if (cmd[7]) leituras = leituras + 1;
        end else if (nbit > 8 && nbit % 8 == 0) begin
            if (!cmd[7]) begin
                regs[endereco] = dado_in; escritas = escritas + 1;
                $display("[ADXL345] escrita reg 0x%02h = 0x%02h", endereco, dado_in);
            end
            if (cmd[6]) endereco = endereco + 1;
            dado_out = regs[endereco];
        end
    end
    always @(negedge SCLK) if (!CS_N) begin 
        if (nbit >= 8) begin
            MISO <= dado_out[7];
            dado_out = {dado_out[6:0], 1'b0};
        end
    end

//Captura dos pixels VGA
    reg [9:0] h1, v1, h2, v2;
    integer   quadro = 0;
    integer   arq = 0;
    reg       gravar = 0;
    reg [8*40-1:0] nome;
    reg [9:0] salvar_quadro [0:15];
    integer   n_salvar = 0, idx_img = 0;

    always @(posedge clk) begin
        if (dut.pix_en) begin
            h2 <= h1; v2 <= v1;
            h1 <= dut.hcount; v1 <= dut.vcount;
        end
    end

    reg pix_en_d = 0;
    always @(posedge clk) pix_en_d <= dut.pix_en;
    always @(posedge clk) if (pix_en_d && gravar && h2 < 640 && v2 < 480)
        $fwrite(arq, "%c%c%c", {VGA_R, VGA_R}, {VGA_G, VGA_G}, {VGA_B, VGA_B});

// Salva um quadro completo da tela VGA em arquivo
    task salvar_proximo_quadro(input [8*40-1:0] arquivo);
        begin
            @(posedge clk); wait (dut.frame_tick);         
            wait (dut.hcount == 0 && dut.vcount == 0 && dut.pix_en);
            @(posedge clk);
            arq = $fopen(arquivo, "wb");
            $fwrite(arq, "P6\n640 480\n255\n");
            gravar = 1;
            wait (dut.frame_tick); @(posedge clk); @(posedge clk); @(posedge clk); @(posedge clk);
            gravar = 0;
            $fclose(arq);
            $display("[%0t ms] imagem salva: %0s  (pontos=%h vidas=%0d nivel=%0d estado=%0d)",
                     $time/1000000, arquivo, dut.pontos_bcd, dut.vidas, dut.nivel+1, dut.estado);
        end
    endtask

    task esperar_quadros(input integer n);
        integer j;
        begin
            for (j = 0; j < n; j = j + 1) begin
                @(posedge clk); wait (dut.frame_tick); @(posedge clk);
            end
        end
    endtask

    task apertar(input integer qual);
        begin
            KEY[qual] = 0; #40_000_000; KEY[qual] = 1; #40_000_000;
        end
    endtask

    integer t_hs_desce = 0, t_hs_ant = 0, periodo_h = 0, largura_hs = 0;
    always @(negedge VGA_HS) begin
        periodo_h = $time - t_hs_desce; t_hs_desce = $time;
    end
    always @(posedge VGA_HS) largura_hs = $time - t_hs_desce;

    // roteiro do teste
    initial begin
        $display("=== Simulacao: Chuva de Meteoros ===");
        SW[0] = 0;                        // modo botoes
        esperar_quadros(3);
        $display("VGA: periodo da linha = %0d ns (esperado 32000), hsync = %0d ns (esperado 3840)",
                 periodo_h, largura_hs);
        $display("ADXL345: %0d escritas de configuracao, %0d leituras", escritas, leituras);
        salvar_proximo_quadro("sim/imagens/icarus_01_tela_inicial.ppm");

        apertar(0);                     
        esperar_quadros(150);
        salvar_proximo_quadro("sim/imagens/icarus_02_jogando.ppm");

        KEY[1] = 0; esperar_quadros(40); KEY[1] = 1;
        $display("nave_x apos segurar KEY1: %0d (inicio 304)", dut.nave_x);

        // modo acelerometro
        SW[0] = 1; sens_x = -16'sd120;
        esperar_quadros(30);
        $display("acel_x filtrado = %0d, nave_x = %0d, LEDR = %b", dut.acel_x, dut.nave_x, LEDR);
        sens_x = 16'sd0;

        SW[2] = 1; esperar_quadros(5);
        salvar_proximo_quadro("sim/imagens/icarus_03_pausa.ppm");
        SW[2] = 0; esperar_quadros(5);

        SW[0] = 0;
        while (dut.estado != 2'd3) begin
            esperar_quadros(1);
            if (dut.flash && dut.u_jogo.cont_flash == 4'd11)
                $display("[%0t ms] nave atingida! vidas=%0d pontos=%h",
                         $time/1000000, dut.vidas, dut.pontos_bcd);
        end
        esperar_quadros(40);
        salvar_proximo_quadro("sim/imagens/icarus_04_fim_de_jogo.ppm");
        $display("HEX3..0 = %b %b %b %b ; LEDR = %b", HEX3, HEX2, HEX1, HEX0, LEDR);
        $display("=== fim da simulacao ===");
        $finish;
    end
endmodule
