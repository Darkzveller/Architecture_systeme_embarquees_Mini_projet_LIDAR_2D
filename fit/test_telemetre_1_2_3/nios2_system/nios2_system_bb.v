
module nios2_system (
	clk_clk,
	hex_out_hex0,
	hex_out_hex1,
	hex_out_hex2,
	hex_out_hex3,
	hex_out_hex4,
	hex_out_hex5,
	key_external_connection_export,
	led_external_connection_export,
	pwm01_output,
	reset_reset_n,
	sw_external_connection_export);	

	input		clk_clk;
	output	[6:0]	hex_out_hex0;
	output	[6:0]	hex_out_hex1;
	output	[6:0]	hex_out_hex2;
	output	[6:0]	hex_out_hex3;
	output	[6:0]	hex_out_hex4;
	output	[6:0]	hex_out_hex5;
	input	[1:0]	key_external_connection_export;
	output	[9:0]	led_external_connection_export;
	output		pwm01_output;
	input		reset_reset_n;
	input	[9:0]	sw_external_connection_export;
endmodule
