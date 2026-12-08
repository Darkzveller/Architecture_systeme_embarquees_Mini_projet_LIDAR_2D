library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;


entity DE10_Lite_Computer is
    Port (
        -- Clock pins
        CLOCK_50          : in  std_logic;
        CLOCK2_50         : in  std_logic;
        CLOCK_ADC_10      : in  std_logic;

        -- ARDUINO
        ARDUINO_IO        : inout std_logic_vector(15 downto 0);
        ARDUINO_RESET_N   : inout std_logic;

        -- SDRAM
        DRAM_ADDR         : out std_logic_vector(12 downto 0);
        DRAM_BA           : out std_logic_vector(1 downto 0);
        DRAM_CAS_N        : out std_logic;
        DRAM_CKE          : out std_logic;
        DRAM_CLK          : out std_logic;
        DRAM_CS_N         : out std_logic;
        DRAM_DQ           : inout std_logic_vector(15 downto 0);
        DRAM_LDQM         : out std_logic;
        DRAM_RAS_N        : out std_logic;
        DRAM_UDQM         : out std_logic;
        DRAM_WE_N         : out std_logic;

        -- Accelerometer
        G_SENSOR_CS_N     : out std_logic;
        G_SENSOR_INT      : in  std_logic_vector(2 downto 1);
        G_SENSOR_SCLK     : out std_logic;
        G_SENSOR_SDI      : inout std_logic;
        G_SENSOR_SDO      : inout std_logic;

        -- 40-Pin Headers
        GPIO              : inout std_logic_vector(35 downto 0);

        -- Seven Segment Displays
        HEX0              : out std_logic_vector(7 downto 0);
        HEX1              : out std_logic_vector(7 downto 0);
        HEX2              : out std_logic_vector(7 downto 0);
        HEX3              : out std_logic_vector(7 downto 0);
        HEX4              : out std_logic_vector(7 downto 0);
        HEX5              : out std_logic_vector(7 downto 0);

        -- Pushbuttons
        KEY               : in  std_logic_vector(1 downto 0);

        -- LEDs
        LEDR              : out std_logic_vector(9 downto 0);

        -- Slider Switches
        SW                : in  std_logic_vector(9 downto 0);

        -- VGA
        VGA_B             : out std_logic_vector(3 downto 0);
        VGA_G             : out std_logic_vector(3 downto 0);
        VGA_HS            : out std_logic;
        VGA_R             : out std_logic_vector(3 downto 0);
        VGA_VS            : out std_logic
    );
end entity;

architecture Behavioral of DE10_Lite_Computer is

    signal sdram_dqm : std_logic_vector(1 downto 0);
    signal pushbuttons : std_logic_vector(1 downto 0);

    component Computer_System is
        port (
            arduino_gpio_export          : inout std_logic_vector(15 downto 0);
            arduino_reset_n_export       : out   std_logic;
            data_out_neopixel_data_out   : out   std_logic;
            hex_out_hex0                 : out   std_logic_vector(6 downto 0);
            hex_out_hex1                 : out   std_logic_vector(6 downto 0);
            hex_out_hex2                 : out   std_logic_vector(6 downto 0);
            hex_out_hex3                 : out   std_logic_vector(6 downto 0);
            hex_out_hex4                 : out   std_logic_vector(6 downto 0);
            hex_out_hex5                 : out   std_logic_vector(6 downto 0);
            leds_export                  : out   std_logic_vector(9 downto 0);
            pushbuttons_export           : in    std_logic_vector(1 downto 0);
            sdram_addr                   : out   std_logic_vector(12 downto 0);
            sdram_ba                     : out   std_logic_vector(1 downto 0);
            sdram_cas_n                  : out   std_logic;
            sdram_cke                    : out   std_logic;
            sdram_cs_n                   : out   std_logic;
            sdram_dq                     : inout std_logic_vector(15 downto 0);
            sdram_dqm                    : out   std_logic_vector(1 downto 0);
            sdram_ras_n                  : out   std_logic;
            sdram_we_n                   : out   std_logic;
            sdram_clk_clk                : out   std_logic;
            servo_new_signal             : out   std_logic;
            slider_switches_export       : in    std_logic_vector(9 downto 0);
            system_pll_ref_clk_clk       : in    std_logic;
            system_pll_ref_reset_reset   : in    std_logic;
            telemetre_new_signal         : out   std_logic;
            telemetre_echo               : in    std_logic;
            telemetre_dist_cm            : out   std_logic_vector(9 downto 0);
            vga_CLK                      : out   std_logic;
            vga_HS                       : out   std_logic;
            vga_VS                       : out   std_logic;
            vga_BLANK                    : out   std_logic;
            vga_SYNC                     : out   std_logic;
            vga_R                        : out   std_logic_vector(3 downto 0);
            vga_G                        : out   std_logic_vector(3 downto 0);
            vga_B                        : out   std_logic_vector(3 downto 0);
            video_pll_ref_clk_clk        : in    std_logic;
            video_pll_ref_reset_reset    : in    std_logic
        );
    end component Computer_System;

begin

    -- SDRAM et boutons : meme polarite que le projet original.
    DRAM_UDQM <= sdram_dqm(1);
    DRAM_LDQM <= sdram_dqm(0);
    pushbuttons <= not KEY;

    -- Notre IP avalon_hex6 fournit deja des segments actifs a 0.
    HEX0(7) <= '1';
    HEX1(7) <= '1';
    HEX2(7) <= '1';
    HEX3(7) <= '1';
    HEX4(7) <= '1';
    HEX5(7) <= '1';

    -- ECHO : entree, ne pas piloter depuis le FPGA.
    GPIO(3) <= 'Z';

    -- Sorties logiques de test uniquement, pas une alimentation.
    GPIO(8) <= '1';
    GPIO(9) <= '0';
    GPIO(7 downto 4) <= (others => 'Z');
    GPIO(35 downto 10) <= (others => 'Z');

    -- Accelerometre inutilise : deselectionner le composant.
    G_SENSOR_CS_N <= '1';
    G_SENSOR_SCLK <= '0';
    G_SENSOR_SDI <= 'Z';
    G_SENSOR_SDO <= 'Z';

    -- LEDR est pilote par le telemetre ; le PIO LEDs reste non raccorde.
    The_System : component Computer_System
        port map (
            arduino_gpio_export          => ARDUINO_IO,
            arduino_reset_n_export       => ARDUINO_RESET_N,
            data_out_neopixel_data_out   => GPIO(2),
            hex_out_hex0                 => HEX0(6 downto 0),
            hex_out_hex1                 => HEX1(6 downto 0),
            hex_out_hex2                 => HEX2(6 downto 0),
            hex_out_hex3                 => HEX3(6 downto 0),
            hex_out_hex4                 => HEX4(6 downto 0),
            hex_out_hex5                 => HEX5(6 downto 0),
            leds_export                  => open,
            pushbuttons_export           => pushbuttons,
            sdram_addr                   => DRAM_ADDR,
            sdram_ba                     => DRAM_BA,
            sdram_cas_n                  => DRAM_CAS_N,
            sdram_cke                    => DRAM_CKE,
            sdram_cs_n                   => DRAM_CS_N,
            sdram_dq                     => DRAM_DQ,
            sdram_dqm                    => sdram_dqm,
            sdram_ras_n                  => DRAM_RAS_N,
            sdram_we_n                   => DRAM_WE_N,
            sdram_clk_clk                => DRAM_CLK,
            servo_new_signal             => GPIO(0),
            slider_switches_export       => SW,
            system_pll_ref_clk_clk       => CLOCK_50,
            system_pll_ref_reset_reset   => '0',
            telemetre_new_signal         => GPIO(1),
            telemetre_echo               => GPIO(3),
            telemetre_dist_cm            => LEDR,
            vga_CLK                      => open,
            vga_HS                       => VGA_HS,
            vga_VS                       => VGA_VS,
            vga_BLANK                    => open,
            vga_SYNC                     => open,
            vga_R                        => VGA_R,
            vga_G                        => VGA_G,
            vga_B                        => VGA_B,
            video_pll_ref_clk_clk        => CLOCK2_50,
            video_pll_ref_reset_reset    => '0'
        );

end architecture Behavioral;
