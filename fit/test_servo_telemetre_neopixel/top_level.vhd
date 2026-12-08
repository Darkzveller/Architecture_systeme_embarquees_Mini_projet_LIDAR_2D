library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_level is
    Port (
        MAX10_CLK1_50 : in  STD_LOGIC;
        KEY           : in  STD_LOGIC_VECTOR(1 downto 0);
        SW            : in  STD_LOGIC_VECTOR(9 downto 0);
        LEDR          : out STD_LOGIC_VECTOR(9 downto 0);
        HEX0          : out STD_LOGIC_VECTOR(7 downto 0);
        HEX1          : out STD_LOGIC_VECTOR(7 downto 0);
        HEX2          : out STD_LOGIC_VECTOR(7 downto 0);
        HEX3          : out STD_LOGIC_VECTOR(7 downto 0);
        HEX4          : out STD_LOGIC_VECTOR(7 downto 0);
        HEX5          : out STD_LOGIC_VECTOR(7 downto 0);
        GPIO          : inout STD_LOGIC_VECTOR(35 downto 0)
    );
end top_level;

architecture Structural of top_level is

    component nios2_system is
        port (
            clk_clk                        : in  STD_LOGIC;
            hex_out_hex0                   : out STD_LOGIC_VECTOR(6 downto 0);
            hex_out_hex1                   : out STD_LOGIC_VECTOR(6 downto 0);
            hex_out_hex2                   : out STD_LOGIC_VECTOR(6 downto 0);
            hex_out_hex3                   : out STD_LOGIC_VECTOR(6 downto 0);
            hex_out_hex4                   : out STD_LOGIC_VECTOR(6 downto 0);
            hex_out_hex5                   : out STD_LOGIC_VECTOR(6 downto 0);
            key_external_connection_export : in  STD_LOGIC_VECTOR(1 downto 0);
            reset_reset_n                  : in  STD_LOGIC;
            servo_new_signal               : out STD_LOGIC;
            sw_external_connection_export  : in  STD_LOGIC_VECTOR(9 downto 0);
            telemetre_new_signal           : out STD_LOGIC;
            telemetre_echo                 : in  STD_LOGIC;
            telemetre_dist_cm              : out STD_LOGIC_VECTOR(9 downto 0);
            data_out_neopixel_data_out     : out STD_LOGIC
        );
    end component nios2_system;

begin

    U0 : component nios2_system
        port map (
            clk_clk                        => MAX10_CLK1_50,
            hex_out_hex0                   => HEX0(6 downto 0),
            hex_out_hex1                   => HEX1(6 downto 0),
            hex_out_hex2                   => HEX2(6 downto 0),
            hex_out_hex3                   => HEX3(6 downto 0),
            hex_out_hex4                   => HEX4(6 downto 0),
            hex_out_hex5                   => HEX5(6 downto 0),
            key_external_connection_export => KEY,
            reset_reset_n                  => KEY(0),
            servo_new_signal               => GPIO(0), -- PWM servo
            sw_external_connection_export  => SW,
            telemetre_new_signal           => GPIO(1), -- TRIG
            telemetre_echo                 => GPIO(3), -- ECHO (niveau 3,3 V)
            telemetre_dist_cm              => LEDR,
            data_out_neopixel_data_out     => GPIO(2)  -- DIN NeoPixel
        );

    -- Desactivation des points decimaux
    HEX0(7) <= '1';
    HEX1(7) <= '1';
    HEX2(7) <= '1';
    HEX3(7) <= '1';
    HEX4(7) <= '1';
    HEX5(7) <= '1';

    -- ECHO en entree
    GPIO(3) <= 'Z';

    -- Sorties logiques de test a vide (pas des alimentations)
    GPIO(8) <= '1'; -- 3,3 V logique
    GPIO(9) <= '0'; -- 0 V logique

    -- GPIO non utilises en haute impedance
    GPIO(7 downto 4)   <= (others => 'Z');
    GPIO(35 downto 10) <= (others => 'Z');

end Structural;
