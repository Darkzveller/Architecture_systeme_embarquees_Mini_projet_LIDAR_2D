library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity top_level_test_neopixel is
    port (
        MAX10_CLK1_50 : in std_logic;
        KEY : in std_logic_vector(0 downto 0);
        SW : in std_logic_vector(9 downto 0);
        LEDR : out std_logic_vector(9 downto 0);
        GPIO : out std_logic_vector(2 downto 2)
    );
end top_level_test_neopixel;

architecture Structural of top_level_test_neopixel is
    constant NB_LED : positive := 12;
    signal SW_META, SW_SYNC : std_logic_vector(9 downto 0);
    signal COULEURS : std_logic_vector(24*NB_LED-1 downto 0);
    signal BUSY, START : std_logic;
    signal RESET_META, RESET_N : std_logic;
begin
    -- Assertion asynchrone, relachement synchronise du reset physique.
    process(MAX10_CLK1_50, KEY(0))
    begin
        if KEY(0) = '0' then
            RESET_META <= '0'; RESET_N <= '0';
        elsif rising_edge(MAX10_CLK1_50) then
            RESET_META <= '1'; RESET_N <= RESET_META;
        end if;
    end process;
    process(MAX10_CLK1_50, RESET_N)
    begin
        if RESET_N = '0' then
            SW_META <= (others => '0'); SW_SYNC <= (others => '0');
        elsif rising_edge(MAX10_CLK1_50) then
            SW_META <= SW; SW_SYNC <= SW_META;
        end if;
    end process;
    -- SW3..0 : numero de LED; SW4 rouge, SW5 vert, SW6 bleu;
    -- SW7 toutes les LED; SW9..8 intensite (8,16,32,64).
    process(SW_SYNC)
        variable LUMINOSITE : std_logic_vector(7 downto 0);
        variable R,G,B : std_logic_vector(7 downto 0);
        variable INDEX_LED : natural;
        variable TRAME : std_logic_vector(24*NB_LED-1 downto 0);
    begin
        case SW_SYNC(9 downto 8) is
            when "00" => LUMINOSITE := x"08";
            when "01" => LUMINOSITE := x"10";
            when "10" => LUMINOSITE := x"20";
            when others => LUMINOSITE := x"40";
        end case;
        R := x"00"; G := x"00"; B := x"00";
        if SW_SYNC(4) = '1' then R := LUMINOSITE; end if;
        if SW_SYNC(5) = '1' then G := LUMINOSITE; end if;
        if SW_SYNC(6) = '1' then B := LUMINOSITE; end if;
        INDEX_LED := to_integer(unsigned(SW_SYNC(3 downto 0)));
        TRAME := (others => '0');
        for I in 0 to NB_LED-1 loop
            if I = INDEX_LED or SW_SYNC(7) = '1' then
                TRAME(24*(NB_LED-I)-1 downto 24*(NB_LED-I-1)) := G & R & B;
            end if;
        end loop;
        COULEURS <= TRAME;
    end process;
    -- Rafraichissement continu des couleurs, une trame a la fois.
    START <= not BUSY;
    U_NEOPIXEL : entity work.NEOPIXEL(Behavioral)
        generic map (NB_LED => NB_LED)
        port map (CLK => MAX10_CLK1_50, RESET_N => RESET_N,
                  COULEURS => COULEURS, START => START, DATA_OUT => GPIO(2), BUSY => BUSY);
    LEDR <= SW_SYNC;
end Structural;
