// Gerador de sincronismo VGA 640x480 @ 60 Hz
module vga_sync (
    input  wire       clk,      
    input  wire       rst,
    output reg        pix_en,   
    output reg  [9:0] hcount,   
    output reg  [9:0] vcount, 
    output wire       hsync,
    output wire       vsync,
    output wire       visivel,  
    output wire       frame_tick   // pulso no fim da area visivel (atualiza o jogo)
);

// Parametros padrao VGA 640x480
    localparam H_VIS = 640, H_FP = 16, H_SYNC = 96, H_BP = 48;
    localparam H_TOT = H_VIS + H_FP + H_SYNC + H_BP;   // 800
    localparam V_VIS = 480, V_FP = 10, V_SYNC = 2,  V_BP = 33;
    localparam V_TOT = V_VIS + V_FP + V_SYNC + V_BP;   // 525

    always @(posedge clk) begin
        if (rst) pix_en <= 1'b0;
        else     pix_en <= ~pix_en;
    end

// Contadores horizontal e vertical
    always @(posedge clk) begin
        if (rst) begin
            hcount <= 10'd0;
            vcount <= 10'd0;
        end else if (pix_en) begin
            if (hcount == H_TOT - 1) begin
                hcount <= 10'd0;
                vcount <= (vcount == V_TOT - 1) ? 10'd0 : vcount + 10'd1;
            end else begin
                hcount <= hcount + 10'd1;
            end
        end
    end

// Pulsos de sincronismo ativos em nivel baixo
    assign hsync   = ~((hcount >= H_VIS + H_FP) && (hcount < H_VIS + H_FP + H_SYNC));
    assign vsync   = ~((vcount >= V_VIS + V_FP) && (vcount < V_VIS + V_FP + V_SYNC));
    assign visivel = (hcount < H_VIS) && (vcount < V_VIS);

    assign frame_tick = pix_en && (hcount == 10'd0) && (vcount == V_VIS);
endmodule
