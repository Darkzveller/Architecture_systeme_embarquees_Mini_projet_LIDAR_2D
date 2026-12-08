
module Computer_System (
	arduino_gpio_export,
	arduino_reset_n_export,
	data_out_neopixel_data_out,
	hex_out_hex0,
	hex_out_hex1,
	hex_out_hex3,
	hex_out_hex2,
	hex_out_hex4,
	hex_out_hex5,
	leds_export,
	pushbuttons_export,
	sdram_addr,
	sdram_ba,
	sdram_cas_n,
	sdram_cke,
	sdram_cs_n,
	sdram_dq,
	sdram_dqm,
	sdram_ras_n,
	sdram_we_n,
	sdram_clk_clk,
	servo_new_signal,
	slider_switches_export,
	system_pll_ref_clk_clk,
	system_pll_ref_reset_reset,
	telemetre_new_signal,
	telemetre_echo,
	telemetre_dist_cm,
	vga_CLK,
	vga_HS,
	vga_VS,
	vga_BLANK,
	vga_SYNC,
	vga_R,
	vga_G,
	vga_B,
	video_pll_ref_clk_clk,
	video_pll_ref_reset_reset);	

	inout	[15:0]	arduino_gpio_export;
	output		arduino_reset_n_export;
	output		data_out_neopixel_data_out;
	output	[6:0]	hex_out_hex0;
	output	[6:0]	hex_out_hex1;
	output	[6:0]	hex_out_hex3;
	output	[6:0]	hex_out_hex2;
	output	[6:0]	hex_out_hex4;
	output	[6:0]	hex_out_hex5;
	output	[9:0]	leds_export;
	input	[1:0]	pushbuttons_export;
	output	[12:0]	sdram_addr;
	output	[1:0]	sdram_ba;
	output		sdram_cas_n;
	output		sdram_cke;
	output		sdram_cs_n;
	inout	[15:0]	sdram_dq;
	output	[1:0]	sdram_dqm;
	output		sdram_ras_n;
	output		sdram_we_n;
	output		sdram_clk_clk;
	output		servo_new_signal;
	input	[9:0]	slider_switches_export;
	input		system_pll_ref_clk_clk;
	input		system_pll_ref_reset_reset;
	output		telemetre_new_signal;
	input		telemetre_echo;
	output	[9:0]	telemetre_dist_cm;
	output		vga_CLK;
	output		vga_HS;
	output		vga_VS;
	output		vga_BLANK;
	output		vga_SYNC;
	output	[3:0]	vga_R;
	output	[3:0]	vga_G;
	output	[3:0]	vga_B;
	input		video_pll_ref_clk_clk;
	input		video_pll_ref_reset_reset;
endmodule
