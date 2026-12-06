-- Top Level de test sur DE10-Lite (partie 1.2.2)
-- Relie le telemetre aux LED et aux afficheurs sept segments.
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TOP_LEVEL_TESTE_TELEMETRE_1_2_2_SEG is
    generic(
        F_CLK_KHZ           : positive := 50_000;
        DUREE_TRIG_US       : positive := 10;
        PERIODE_MESURE_MS   : positive := 60;
        DUREE_INVALIDE_MS   : positive := 40;
        VITESSE_SON         : positive := 340;
        DIST_MIN_CM         : natural  := 2;
        DIST_MAX_CM         : positive := 400;
        DUREE_MOYENNE_MS    : positive := 250;
        FILTRE_ACTIF        : boolean  := false
    );
    Port (
        CLK     : in  STD_LOGIC;
        RST_N   : in  STD_LOGIC;
        TRIG    : out STD_LOGIC;
        ECHO    : in  STD_LOGIC;
        DIST_CM : out STD_LOGIC_VECTOR(9 downto 0);
        HEX0    : out STD_LOGIC_VECTOR(0 to 7);
        HEX1    : out STD_LOGIC_VECTOR(0 to 7);
        HEX2    : out STD_LOGIC_VECTOR(0 to 7)
    );
end TOP_LEVEL_TESTE_TELEMETRE_1_2_2_SEG;

architecture Behavioral of TOP_LEVEL_TESTE_TELEMETRE_1_2_2_SEG is

    -- Liaison entre le telemetre et les afficheurs
    signal DISTANCE : STD_LOGIC_VECTOR(9 downto 0);
    signal DISTANCE_DEC : integer range 0 to 2**DISTANCE'length-1;
    constant HORS_PLAGE : integer := 2**DISTANCE'length-1;

    -- Chiffres decimaux sur 4 bits
    signal UNITES    : STD_LOGIC_VECTOR(3 downto 0);
    signal DIZAINES  : STD_LOGIC_VECTOR(3 downto 0);
    signal CENTAINES : STD_LOGIC_VECTOR(3 downto 0);

    -- Segments A a G
    signal SEG_UNITES    : STD_LOGIC_VECTOR(0 to 6);
    signal SEG_DIZAINES  : STD_LOGIC_VECTOR(0 to 6);
    signal SEG_CENTAINES : STD_LOGIC_VECTOR(0 to 6);

begin

    -- Instanciation du telemetre
    U_TELEMETRE : entity work.TELEMETRE_US_HC_SR04(Behavioral)
        generic map(
            F_CLK_KHZ         => F_CLK_KHZ,
            DUREE_TRIG_US     => DUREE_TRIG_US,
            PERIODE_MESURE_MS => PERIODE_MESURE_MS,
            DUREE_INVALIDE_MS => DUREE_INVALIDE_MS,
            VITESSE_SON       => VITESSE_SON,
            DIST_MIN_CM       => DIST_MIN_CM,
            DIST_MAX_CM       => DIST_MAX_CM,
            DUREE_MOYENNE_MS  => DUREE_MOYENNE_MS,
            FILTRE_ACTIF      => FILTRE_ACTIF
        )
        port map(
            CLK     => CLK,
            RST_N   => RST_N,
            TRIG    => TRIG,
            ECHO    => ECHO,
            DIST_CM => DISTANCE
        );

    -- Affichage binaire sur les LED
    DIST_CM <= DISTANCE;

    -- Decomposition de la distance en trois chiffres decimaux
    DISTANCE_DEC <= to_integer(unsigned(DISTANCE));
    UNITES    <= STD_LOGIC_VECTOR(to_unsigned(DISTANCE_DEC mod 10, 4));
    DIZAINES  <= STD_LOGIC_VECTOR(to_unsigned((DISTANCE_DEC / 10) mod 10, 4));
    CENTAINES <= STD_LOGIC_VECTOR(to_unsigned((DISTANCE_DEC / 100) mod 10, 4));

    -- Instanciation des trois encodeurs (actifs a 0)
    U_HEX0 : entity work.SEVEN_SEG(COMB)
        port map(Data => UNITES, Pol => '0', Segout => SEG_UNITES);

    U_HEX1 : entity work.SEVEN_SEG(COMB)
        port map(Data => DIZAINES, Pol => '0', Segout => SEG_DIZAINES);

    U_HEX2 : entity work.SEVEN_SEG(COMB)
        port map(Data => CENTAINES, Pol => '0', Segout => SEG_CENTAINES);

    -- Point decimal eteint ; trois tirets si distance invalide ou > 999
    HEX0 <= SEG_UNITES & '1' when DISTANCE_DEC /= HORS_PLAGE and DISTANCE_DEC <= 999 else "11111101";
    HEX1 <= SEG_DIZAINES & '1' when DISTANCE_DEC /= HORS_PLAGE and DISTANCE_DEC <= 999 else "11111101";
    HEX2 <= SEG_CENTAINES & '1' when DISTANCE_DEC /= HORS_PLAGE and DISTANCE_DEC <= 999 else "11111101";

end Behavioral;
