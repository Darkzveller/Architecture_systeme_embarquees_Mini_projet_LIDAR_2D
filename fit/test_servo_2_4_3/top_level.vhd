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
            clk_clk : in STD_LOGIC;

            hex_out_hex0 : out STD_LOGIC_VECTOR(6 downto 0);
            hex_out_hex1 : out STD_LOGIC_VECTOR(6 downto 0);
            hex_out_hex2 : out STD_LOGIC_VECTOR(6 downto 0);
            hex_out_hex3 : out STD_LOGIC_VECTOR(6 downto 0);
            hex_out_hex4 : out STD_LOGIC_VECTOR(6 downto 0);
            hex_out_hex5 : out STD_LOGIC_VECTOR(6 downto 0);

            key_external_connection_export :
                in STD_LOGIC_VECTOR(1 downto 0);

            reset_reset_n : in STD_LOGIC;

            sw_external_connection_export :
                in STD_LOGIC_VECTOR(9 downto 0);

            -- Telemetre ultrason
            telemetre_new_signal : out STD_LOGIC;
            telemetre_echo       : in  STD_LOGIC;
            telemetre_dist_cm    : out STD_LOGIC_VECTOR(9 downto 0);

            -- Servomoteur
            servo_new_signal     : out STD_LOGIC
        );
    end component nios2_system;

begin

    -- Instanciation du SoC genere par Platform Designer
    U0 : component nios2_system
        port map (
            clk_clk => MAX10_CLK1_50,

            hex_out_hex0 => HEX0(6 downto 0),
            hex_out_hex1 => HEX1(6 downto 0),
            hex_out_hex2 => HEX2(6 downto 0),
            hex_out_hex3 => HEX3(6 downto 0),
            hex_out_hex4 => HEX4(6 downto 0),
            hex_out_hex5 => HEX5(6 downto 0),

            key_external_connection_export => KEY,
            reset_reset_n                  => KEY(0),
            sw_external_connection_export  => SW,

            -- Telemetre ultrason
            telemetre_new_signal => GPIO(1), -- TRIG
            telemetre_echo       => GPIO(3), -- ECHO
            telemetre_dist_cm    => LEDR,

            -- Servomoteur
            servo_new_signal     => GPIO(0)  -- PWM
        );

    -- Desactivation des points decimaux
    HEX0(7) <= '1';
    HEX1(7) <= '1';
    HEX2(7) <= '1';
    HEX3(7) <= '1';
    HEX4(7) <= '1';
    HEX5(7) <= '1';

    -- GPIO(0) : sortie PWM du servomoteur
    -- GPIO(1) : sortie TRIG du telemetre
    -- GPIO(3) : entree ECHO du telemetre
    -- Les autres GPIO restent en haute impedance

    GPIO(35 downto 2) <= (others => 'Z');

end Structural;