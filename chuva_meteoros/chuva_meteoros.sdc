# Restricoes de tempo - Chuva de Meteoros (DE10-Lite, clock de 50 MHz)
create_clock -name clk50 -period 20.000 [get_ports {MAX10_CLK1_50}]
derive_clock_uncertainty

set origem_video [get_registers {*u_vga|hcount[*] *u_vga|vcount[*] *u_tela|s1_*}]
set origem_jogo  [get_registers {*u_jogo|*}]
set destino_video [get_registers {*u_tela|s1_* *u_tela|vga_*}]

set_multicycle_path -setup 2 -from $origem_video -to $destino_video
set_multicycle_path -hold  1 -from $origem_video -to $destino_video
set_multicycle_path -setup 2 -from $origem_jogo  -to $destino_video
set_multicycle_path -hold  1 -from $origem_jogo  -to $destino_video


set_false_path -from [get_ports {KEY[*] SW[*] GSENSOR_SDO}]
set_false_path -to   [get_ports {LEDR[*] HEX0[*] HEX1[*] HEX2[*] HEX3[*] HEX4[*] HEX5[*]}]
set_false_path -to   [get_ports {GSENSOR_CS_N GSENSOR_SCLK GSENSOR_SDI}]
set_false_path -to   [get_ports {VGA_R[*] VGA_G[*] VGA_B[*] VGA_HS VGA_VS}]
