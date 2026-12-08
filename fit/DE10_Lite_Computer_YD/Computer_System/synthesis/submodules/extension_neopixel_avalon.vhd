library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity EXTENSION_NEOPIXEL_AVALON is
    generic (
        NB_LED      : positive range 1 to 15 := 12;
        F_CLK_KHZ   : positive := 50000;
        T_BIT_NS    : positive := 1240;
        T0H_NS      : positive := 360;
        T1H_NS      : positive := 760;
        T_RESET_US  : positive := 300
    );
    port (
        CLK        : in  std_logic;
        RESET_N    : in  std_logic;
        CHIPSELECT : in  std_logic;
        ADDRESS    : in  std_logic_vector(3 downto 0);
        WRITE_N    : in  std_logic;
        READ_N     : in  std_logic;
        WRITEDATA  : in  std_logic_vector(31 downto 0);
        READDATA   : out std_logic_vector(31 downto 0);
        DATA_OUT   : out std_logic
    );
end EXTENSION_NEOPIXEL_AVALON;

architecture Behavioral of EXTENSION_NEOPIXEL_AVALON is
    -- 0..NB_LED-1 : registres RGB; registre 15 : commande / statut.
    constant REG_COMMANDE : natural := 15;
    signal COULEURS_REG : std_logic_vector(24*NB_LED-1 downto 0);
    signal START_REG    : std_logic;
    signal BUSY_INTERNE : std_logic;
    signal BUSY_TOTAL   : std_logic;
begin
    BUSY_TOTAL <= BUSY_INTERNE or START_REG;

    process(CLK, RESET_N)
        variable NUM_LED : natural;
    begin
        if RESET_N = '0' then
            COULEURS_REG <= (others => '0');
            START_REG <= '0';
        elsif rising_edge(CLK) then
            START_REG <= '0';
            if CHIPSELECT = '1' and WRITE_N = '0' then
                NUM_LED := to_integer(unsigned(ADDRESS));
                if NUM_LED < NB_LED then
                    -- Le C ecrit 0x00RRGGBB; conversion vers GRB pour le WS2812.
                    COULEURS_REG(24*(NB_LED-NUM_LED)-1 downto 24*(NB_LED-NUM_LED-1))
                        <= WRITEDATA(15 downto 8) & WRITEDATA(23 downto 16) & WRITEDATA(7 downto 0);
                elsif NUM_LED = REG_COMMANDE then
                    if WRITEDATA(0) = '1' and BUSY_TOTAL = '0' then
                        START_REG <= '1';
                    end if;
                end if;
            end if;
        end if;
    end process;

    process(CHIPSELECT, READ_N, ADDRESS, COULEURS_REG, BUSY_TOTAL)
        variable NUM_LED : natural;
        variable GRB : std_logic_vector(23 downto 0);
    begin
        READDATA <= (others => '0');
        if CHIPSELECT = '1' and READ_N = '0' then
            NUM_LED := to_integer(unsigned(ADDRESS));
            if NUM_LED < NB_LED then
                GRB := COULEURS_REG(24*(NB_LED-NUM_LED)-1 downto 24*(NB_LED-NUM_LED-1));
                READDATA <= x"00" & GRB(15 downto 8) & GRB(23 downto 16) & GRB(7 downto 0);
            elsif NUM_LED = REG_COMMANDE then
                READDATA <= (31 downto 1 => '0') & BUSY_TOTAL;
            end if;
        end if;
    end process;

    U_NEOPIXEL : entity work.NEOPIXEL(Behavioral)
        generic map (NB_LED => NB_LED, F_CLK_KHZ => F_CLK_KHZ,
                     T_BIT_NS => T_BIT_NS, T0H_NS => T0H_NS,
                     T1H_NS => T1H_NS, T_RESET_US => T_RESET_US)
        port map (CLK => CLK, RESET_N => RESET_N, COULEURS => COULEURS_REG,
                  START => START_REG, DATA_OUT => DATA_OUT, BUSY => BUSY_INTERNE);
end Behavioral;
