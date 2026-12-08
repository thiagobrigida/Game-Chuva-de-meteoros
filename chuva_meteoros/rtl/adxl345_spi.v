
// Controlador SPI (modo 3, 1 MHz) para leitura do acelerometro ADXL345
module adxl345_spi (
    input  wire               clk,       
    input  wire               rst,
    output reg                spi_cs_n,
    output reg                spi_sclk,
    output reg                spi_mosi,
    input  wire               spi_miso,
    output reg  signed [15:0] acel_x,     
    output reg  signed [15:0] acel_y,
    output reg                pronto    
);
    reg [4:0] div;
    wire tick = (div == 5'd24);
    always @(posedge clk) begin
        if (rst || tick) div <= 5'd0;
        else             div <= div + 5'd1;
    end

    localparam S_ESPERA = 3'd0,  
               S_CARREGA = 3'd1, 
               S_BITS   = 3'd2, 
               S_FIM    = 3'd3,  
               S_GUARDA = 3'd4;

    reg [2:0]  estado;
    reg [1:0]  passo;       
    reg [15:0] espera;     
    reg [39:0] sr;         
    reg [5:0]  nbits, cont;
    reg        fase;
    reg        miso_r;

    always @(posedge clk) miso_r <= spi_miso;

    wire signed [15:0] bruto_x = {sr[23:16], sr[31:24]};  
    wire signed [15:0] bruto_y = {sr[7:0],   sr[15:8]};   

    always @(posedge clk) begin
        if (rst) begin
            estado   <= S_ESPERA;
            passo    <= 2'd0;
            espera   <= 16'd40000;     
            spi_cs_n <= 1'b1;
            spi_sclk <= 1'b1;
            spi_mosi <= 1'b0;
            sr       <= 40'd0;
            nbits    <= 6'd0;
            cont     <= 6'd0;
            fase     <= 1'b0;
            acel_x   <= 16'sd0;
            acel_y   <= 16'sd0;
            pronto   <= 1'b0;
        end else if (tick) begin
            case (estado)
                S_ESPERA: begin
                    if (espera == 16'd0) estado <= S_CARREGA;
                    else                 espera <= espera - 16'd1;
                end

                S_CARREGA: begin
                    case (passo)
                        2'd0:    begin sr <= {8'h31, 8'h00, 24'd0}; nbits <= 6'd16; end
                        2'd1:    begin sr <= {8'h2D, 8'h08, 24'd0}; nbits <= 6'd16; end
                        default: begin sr <= {8'hF2, 32'd0};        nbits <= 6'd40; end
                    endcase
                    spi_cs_n <= 1'b0;   
                    cont     <= 6'd0;
                    fase     <= 1'b0;
                    estado   <= S_BITS;
                end

                S_BITS: begin
                    if (!fase) begin
                        spi_sclk <= 1'b0;
                        spi_mosi <= sr[39];
                        fase     <= 1'b1;
                    end else begin
                        spi_sclk <= 1'b1;
                        sr       <= {sr[38:0], miso_r};
                        fase     <= 1'b0;
                        cont     <= cont + 6'd1;
                        if (cont == nbits - 6'd1) estado <= S_FIM;
                    end
                end

                S_FIM: begin
                    spi_cs_n <= 1'b1;
                    estado   <= S_GUARDA;
                end

// Filtro passa-baixa para suavizar ruido
                S_GUARDA: begin
                    if (passo == 2'd2) begin
                        acel_x <= acel_x + ((bruto_x - acel_x) >>> 2);
                        acel_y <= acel_y + ((bruto_y - acel_y) >>> 2);
                        pronto <= 1'b1;
                        espera <= 16'd10000; 
                    end else begin
                        passo  <= passo + 2'd1;
                        espera <= 16'd20;    
                    end
                    estado <= S_ESPERA;
                end

                default: estado <= S_ESPERA;
            endcase
        end
    end
endmodule
