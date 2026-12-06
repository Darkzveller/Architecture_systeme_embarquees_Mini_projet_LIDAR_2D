	component nios2_system is
		port (
			clk_clk                        : in  std_logic                    := 'X';             -- clk
			hex_out_hex0                   : out std_logic_vector(6 downto 0);                    -- hex0
			hex_out_hex1                   : out std_logic_vector(6 downto 0);                    -- hex1
			hex_out_hex2                   : out std_logic_vector(6 downto 0);                    -- hex2
			hex_out_hex3                   : out std_logic_vector(6 downto 0);                    -- hex3
			hex_out_hex4                   : out std_logic_vector(6 downto 0);                    -- hex4
			hex_out_hex5                   : out std_logic_vector(6 downto 0);                    -- hex5
			key_external_connection_export : in  std_logic_vector(1 downto 0) := (others => 'X'); -- export
			led_external_connection_export : out std_logic_vector(9 downto 0);                    -- export
			pwm01_output                   : out std_logic;                                       -- output
			reset_reset_n                  : in  std_logic                    := 'X';             -- reset_n
			sw_external_connection_export  : in  std_logic_vector(9 downto 0) := (others => 'X')  -- export
		);
	end component nios2_system;

	u0 : component nios2_system
		port map (
			clk_clk                        => CONNECTED_TO_clk_clk,                        --                     clk.clk
			hex_out_hex0                   => CONNECTED_TO_hex_out_hex0,                   --                 hex_out.hex0
			hex_out_hex1                   => CONNECTED_TO_hex_out_hex1,                   --                        .hex1
			hex_out_hex2                   => CONNECTED_TO_hex_out_hex2,                   --                        .hex2
			hex_out_hex3                   => CONNECTED_TO_hex_out_hex3,                   --                        .hex3
			hex_out_hex4                   => CONNECTED_TO_hex_out_hex4,                   --                        .hex4
			hex_out_hex5                   => CONNECTED_TO_hex_out_hex5,                   --                        .hex5
			key_external_connection_export => CONNECTED_TO_key_external_connection_export, -- key_external_connection.export
			led_external_connection_export => CONNECTED_TO_led_external_connection_export, -- led_external_connection.export
			pwm01_output                   => CONNECTED_TO_pwm01_output,                   --                   pwm01.output
			reset_reset_n                  => CONNECTED_TO_reset_reset_n,                  --                   reset.reset_n
			sw_external_connection_export  => CONNECTED_TO_sw_external_connection_export   --  sw_external_connection.export
		);

