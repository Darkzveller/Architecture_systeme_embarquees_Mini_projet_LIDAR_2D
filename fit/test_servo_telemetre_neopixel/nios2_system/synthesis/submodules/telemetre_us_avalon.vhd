-- Interface Avalon-MM en lecture pour le telemetre ultrason
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TELEMETRE_US_AVALON is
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
        CLK        : in  STD_LOGIC;
        RST_N      : in  STD_LOGIC;
        TRIG       : out STD_LOGIC;
        ECHO       : in  STD_LOGIC;
        DIST_CM    : out STD_LOGIC_VECTOR(9 downto 0);
        READ_N     : in  STD_LOGIC;
        CHIPSELECT : in  STD_LOGIC;
        READDATA   : out STD_LOGIC_VECTOR(31 downto 0)
    );
end TELEMETRE_US_AVALON;

architecture Behavioral of TELEMETRE_US_AVALON is
    signal DISTANCE : STD_LOGIC_VECTOR(9 downto 0);
begin
    -- Instanciation du telemetre de la partie 1.2.2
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

    -- Affichage binaire permanent sur les LED
    DIST_CM <= DISTANCE;

    -- Lecture Avalon combinatoire (latence 0, attente 0)
    READDATA <= STD_LOGIC_VECTOR(resize(unsigned(DISTANCE), READDATA'length))
        when CHIPSELECT = '1' and READ_N = '0' else
        (others => '0');
end architecture Behavioral;
