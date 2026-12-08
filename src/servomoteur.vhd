library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity SERVOMOTEUR is
    generic (
        F_CLK_KHZ       : positive := 50_000;
        PERIODE_PWM_MS  : positive := 20;
        IMPULSION_MIN_US : positive := 1000;
        IMPULSION_MAX_US : positive := 2000
    );
    port (
        CLK       : in  STD_LOGIC;
        RESET_N   : in  STD_LOGIC;
        POSITION  : in  STD_LOGIC_VECTOR(9 downto 0);
        COMMANDE  : out STD_LOGIC
    );
end entity SERVOMOTEUR;

architecture Behavioral of SERVOMOTEUR is
    constant NB_PERIODE : positive := F_CLK_KHZ * PERIODE_PWM_MS;
    constant NB_MIN : positive := (F_CLK_KHZ * IMPULSION_MIN_US + 500) / 1000;
    constant NB_MAX : positive := (F_CLK_KHZ * IMPULSION_MAX_US + 500) / 1000;

    signal CPT_PERIODE : natural range 0 to NB_PERIODE-1;
    signal NB_IMPULSION : natural range NB_MIN to NB_MAX;
    signal POSITION_MEM : natural range 0 to 180;

    -- Synchronisation des interrupteurs asynchrones.
    -- Dans la version Avalon, le registre position sera deja synchrone.
    signal POSITION_META : STD_LOGIC_VECTOR(9 downto 0);
    signal POSITION_SYNC : STD_LOGIC_VECTOR(9 downto 0);
begin
    assert NB_MAX > NB_MIN and NB_MAX < NB_PERIODE
        report "Configuration PWM invalide" severity failure;

    process(CLK, RESET_N)
    begin
        if RESET_N = '0' then
            POSITION_META <= (others => '0');
            POSITION_SYNC <= (others => '0');
        elsif rising_edge(CLK) then
            POSITION_META <= POSITION;
            POSITION_SYNC <= POSITION_META;
        end if;
    end process;

    process(CLK, RESET_N)
        variable ANGLE : natural range 0 to 1023;
    begin
        if RESET_N = '0' then
            CPT_PERIODE <= NB_PERIODE-1;
            NB_IMPULSION <= NB_MIN;
            POSITION_MEM <= 0;
            COMMANDE <= '0';
        elsif rising_edge(CLK) then
            if CPT_PERIODE = NB_PERIODE-1 then
                -- Debut de trame : memorisation de la nouvelle consigne.
                ANGLE := to_integer(unsigned(POSITION_SYNC));
                if ANGLE > 180 then
                    ANGLE := 180;
                end if;
                POSITION_MEM <= ANGLE;
                NB_IMPULSION <= NB_MIN +
                    ((NB_MAX - NB_MIN)*ANGLE + 90)/180;
                CPT_PERIODE <= 0;
                COMMANDE <= '1';
            else
                CPT_PERIODE <= CPT_PERIODE + 1;
                if CPT_PERIODE + 1 >= NB_IMPULSION then
                    COMMANDE <= '0';
                end if;
            end if;
        end if;
    end process;
end architecture Behavioral;
