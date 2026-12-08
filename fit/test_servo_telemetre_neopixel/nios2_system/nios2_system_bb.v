
module nios2_system (
	clk_clk,
	hex_out_hex0,
	hex_out_hex1,
	hex_out_hex2,
	hex_out_hex3,
	hex_out_hex4,
	hex_out_hex5,
	key_external_connection_export,
	reset_reset_n,
	servo_new_signal,
	sw_external_connection_export,
	telemetre_new_signal,
	telemetre_echo,
	telemetre_dist_cm,
	data_out_neopixel_data_out);	

	input		clk_clk;
	output	[6:0]	hex_out_hex0;
	output	[6:0]	hex_out_hex1;
	output	[6:0]	hex_out_hex2;
	output	[6:0]	hex_out_hex3;
	output	[6:0]	hex_out_hex4;
	output	[6:0]	hex_out_hex5;
	input	[1:0]	key_external_connection_export;
	input		reset_reset_n;
	output		servo_new_signal;
	input	[9:0]	sw_external_connection_export;
	output		telemetre_new_signal;
	input		telemetre_echo;
	output	[9:0]	telemetre_dist_cm;
	output		data_out_neopixel_data_out;
endmodule
