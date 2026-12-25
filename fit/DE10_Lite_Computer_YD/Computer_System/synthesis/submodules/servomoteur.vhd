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

    -- Largeur = NB_MIN + ((NB_MAX - NB_MIN)*angle + 90)/180, calculee en
    -- ajoutant un degre par cycle : ni multiplieur ni diviseur (timing).
    constant DELTA     : positive := NB_MAX - NB_MIN;
    constant PAS_ENT   : natural  := DELTA / 180;
    constant PAS_RESTE : natural  := DELTA mod 180;

    signal DEGRES_RESTANTS : natural range 0 to 180;
    signal LARGEUR         : natural range NB_MIN to NB_MAX;
    signal RESTE           : natural range 0 to 179;
    signal CALCUL_EN_COURS : STD_LOGIC;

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
            DEGRES_RESTANTS <= 0;
            LARGEUR <= NB_MIN;
            RESTE <= 90;
            CALCUL_EN_COURS <= '0';
            COMMANDE <= '0';
        elsif rising_edge(CLK) then
            -- Calcul termine en 181 cycles au plus, bien avant NB_MIN
            if CALCUL_EN_COURS = '1' then
                if DEGRES_RESTANTS = 0 then
                    NB_IMPULSION <= LARGEUR;
                    CALCUL_EN_COURS <= '0';
                else
                    DEGRES_RESTANTS <= DEGRES_RESTANTS - 1;
                    if RESTE + PAS_RESTE >= 180 then
                        RESTE <= RESTE + PAS_RESTE - 180;
                        LARGEUR <= LARGEUR + PAS_ENT + 1;
                    else
                        RESTE <= RESTE + PAS_RESTE;
                        LARGEUR <= LARGEUR + PAS_ENT;
                    end if;
                end if;
            end if;

            if CPT_PERIODE = NB_PERIODE-1 then
                -- Debut de trame : memorisation de la nouvelle consigne.
                ANGLE := to_integer(unsigned(POSITION_SYNC));
                if ANGLE > 180 then
                    ANGLE := 180;
                end if;
                DEGRES_RESTANTS <= ANGLE;
                LARGEUR <= NB_MIN;
                RESTE <= 90;
                CALCUL_EN_COURS <= '1';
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
