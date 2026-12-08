# Chuva de Meteoros - DE10-Lite

**GCC260 - Laboratório de Circuitos Digitais (UFLA) - Thiago, Guilherme e João Gabriel**

Jogo desenvolvido em Verilog para a placa FPGA DE10-Lite com saída de vídeo VGA (640x480 @ 60 Hz). O jogador controla uma nave na parte inferior da tela para desviar dos meteoros usando os botões da placa ou o acelerômetro embutido (ADXL345).

## Telas do Jogo

| Tela inicial | Jogando |
|---|---|
| ![](docs/telas/01_tela_inicial.png) | ![](docs/telas/02_jogando.png) |
| **Colisão / Explosão** | **Pausa** |
| ![](docs/telas/03_explosao.png) | ![](docs/telas/04_pausa.png) |
| **Fim de jogo** | |
| ![](docs/telas/05_fim_de_jogo.png) | |

## Controles e Saídas

| Entrada | Função |
|---|---|
| **KEY0 / KEY1** | Iniciar partida / Mover nave (KEY1 = esquerda, KEY0 = direita) |
| **SW0** | Modo de controle (0 = botões, 1 = acelerômetro) |
| **SW1** | Seleciona eixo do acelerômetro (X ou Y) |
| **SW2** | Pausa o jogo |
| **SW4, SW3** | Nível inicial (00 = 1, 01 = 3, 10 = 5, 11 = 7) |
| **SW5** | Inverte direção do acelerômetro |
| **SW6** | Inverte direção dos botões |
| **SW9** | Reset geral |

| Saída | Descrição |
|---|---|
| **VGA** | Vídeo do jogo, placar, nível e vidas |
| **HEX3..HEX0** | Pontuação atual (4 dígitos decimais) |
| **HEX5..HEX4** | Indicador de nível (`L` + número) |
| **LEDR2..LEDR0** | Vidas restantes |
| **LEDR9..LEDR3** | Indicador visual da inclinação da placa |

## Regras
- Cada meteoro desviado soma **1 ponto**.
- A cada **15 pontos** o nível aumenta (até o nível 9), elevando a velocidade e a frequência dos meteoros.
- O jogador começa com **3 vidas** e ganha 2 segundos de invencibilidade após sofrer uma colisão.

## Estrutura dos Módulos (`rtl/`)

- `chuva_meteoros.v`: Módulo top-level que interliga os blocos e mapeia os pinos da DE10-Lite.
- `vga_sync.v`: Gera os sinais de sincronismo VGA (640x480 @ 60 Hz) e os contadores de linha e coluna.
- `game_logic.v`: Máquina de estados do jogo (Início, Jogando, Pausa, Fim), movimentação, colisões e pontuação em BCD.
- `renderer.v`: Gera as cores de cada pixel da tela (fundo, estrelas, meteoros, nave, explosão e textos).
- `text_overlay.v`: Posiciona os textos e valores numéricos na grade da tela.
- `font_rom.v`: ROM com os caracteres 8x8 usados na interface.
- `sprites_rom.v`: ROMs com os sprites 16x16 da nave, meteoros e explosão.
- `adxl345_spi.v`: Interface SPI para configuração e leitura dos eixos X e Y do acelerômetro ADXL345.
- `lfsr16.v`: Gerador de números pseudoaleatórios de 16 bits (LFSR) para posição e velocidade dos meteoros.
- `debounce.v`: Filtro de trepidação (*debounce*) e sincronizador para botões e chaves.
- `hex7seg.v`: Decodificador para os displays de 7 segmentos.

## Como Compilar

1. Abra o arquivo `chuva_meteoros.qpf` no **Quartus Prime**.
2. Execute **Processing -> Start Compilation**.
3. Grave o arquivo `output_files/chuva_meteoros.sof` na placa usando o **Programmer**.