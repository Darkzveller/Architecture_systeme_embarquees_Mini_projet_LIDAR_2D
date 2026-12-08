	nios2_system u0 (
		.clk_clk                        (<connected-to-clk_clk>),                        //                     clk.clk
		.hex_out_hex0                   (<connected-to-hex_out_hex0>),                   //                 hex_out.hex0
		.hex_out_hex1                   (<connected-to-hex_out_hex1>),                   //                        .hex1
		.hex_out_hex2                   (<connected-to-hex_out_hex2>),                   //                        .hex2
		.hex_out_hex3                   (<connected-to-hex_out_hex3>),                   //                        .hex3
		.hex_out_hex4                   (<connected-to-hex_out_hex4>),                   //                        .hex4
		.hex_out_hex5                   (<connected-to-hex_out_hex5>),                   //                        .hex5
		.key_external_connection_export (<connected-to-key_external_connection_export>), // key_external_connection.export
		.reset_reset_n                  (<connected-to-reset_reset_n>),                  //                   reset.reset_n
		.servo_new_signal               (<connected-to-servo_new_signal>),               //                   servo.new_signal
		.sw_external_connection_export  (<connected-to-sw_external_connection_export>),  //  sw_external_connection.export
		.telemetre_new_signal           (<connected-to-telemetre_new_signal>),           //               telemetre.new_signal
		.telemetre_echo                 (<connected-to-telemetre_echo>),                 //                        .echo
		.telemetre_dist_cm              (<connected-to-telemetre_dist_cm>),              //                        .dist_cm
		.data_out_neopixel_data_out     (<connected-to-data_out_neopixel_data_out>)      //       data_out_neopixel.data_out
	);

