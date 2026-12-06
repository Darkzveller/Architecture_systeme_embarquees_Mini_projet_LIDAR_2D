library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TELEMETRE_US_HC_SR04 is
    generic(
        F_CLK_KHZ           : positive := 50_000; -- Frequence de l'horloge en kHz
        DUREE_TRIG_US       : positive := 10;     -- Duree du TRIG en us
        PERIODE_MESURE_MS   : positive := 60;     -- Periode entre deux mesures en ms
        DUREE_INVALIDE_MS   : positive := 40;     -- Duree limite du signal ECHO en ms
        VITESSE_SON         : positive := 340;    -- Vitesse du son en m/s
        DIST_MIN_CM         : natural  := 2;      -- Distance minimale en cm
        DIST_MAX_CM         : positive := 400     -- Distance maximale en cm
    );
    Port (
        CLK     : in  STD_LOGIC;                      -- Horloge systeme
        RST_N   : in  STD_LOGIC;                      -- Reset actif a 0
        TRIG    : out STD_LOGIC;                      -- Commande du capteur
        ECHO    : in  STD_LOGIC;                      -- Retour du capteur
        DIST_CM : out STD_LOGIC_VECTOR(9 downto 0)    -- Distance en cm
    );
end TELEMETRE_US_HC_SR04;

architecture Behavioral of TELEMETRE_US_HC_SR04 is

    -- Calcul du nombre de cycles a partir des parametres du capteur
    -- Frequence en kHz : 1 kHz = 1 cycle/ms
    -- Arrondi superieur pour respecter la duree minimale du TRIG
    constant NB_TRIG : integer := (F_CLK_KHZ * DUREE_TRIG_US + 999) / 1000;
    constant NB_PERIODE : integer := F_CLK_KHZ * PERIODE_MESURE_MS;
    constant LIMITE_MESURE_INVALIDE : integer := F_CLK_KHZ * DUREE_INVALIDE_MS;

    -- Pour 1 cm, le son parcourt 2 cm (aller-retour)
    -- Nombre de cycles = F_CLK_KHZ * 20 / VITESSE_SON
    -- Arrondi au cycle le plus proche
    constant NB_CM : integer := (F_CLK_KHZ * 20 + VITESSE_SON/2) / VITESSE_SON;

    -- Valeur maximale representable sur le bus de sortie
    constant HORS_PLAGE : integer := 2**DIST_CM'length - 1;

    -- Etats de la mesure
    type ETAT_TYPE is (ATTENTE_ECHO, MESURE_ECHO, ATTENTE_PERIODE);
    signal ETAT : ETAT_TYPE;

    -- Compteurs
    signal CPT_PERIODE : integer range 0 to NB_PERIODE-1;
    signal CPT_ECHO    : integer range 0 to LIMITE_MESURE_INVALIDE;

    -- Synchronisation de l'entree ECHO avec l'horloge
    signal ECHO_META : STD_LOGIC;
    signal ECHO_SYNC : STD_LOGIC;

begin

    assert NB_CM > 0 and LIMITE_MESURE_INVALIDE > 1
        report "Erreur : parametres de comptage invalides" severity failure;
    assert NB_TRIG < NB_PERIODE and DUREE_INVALIDE_MS < PERIODE_MESURE_MS
        report "Erreur : temporisations incompatibles" severity failure;
    assert DIST_MIN_CM <= DIST_MAX_CM and DIST_MAX_CM < HORS_PLAGE
        report "Erreur : plage de mesure incompatible avec la sortie" severity failure;

    -- Synchronisation du signal provenant du capteur
    process(CLK, RST_N)
    begin
        if RST_N = '0' then
            ECHO_META <= '0';
            ECHO_SYNC <= '0';
        elsif rising_edge(CLK) then
            ECHO_META <= ECHO;
            ECHO_SYNC <= ECHO_META;
        end if;
    end process;

    -- Generation du TRIG et mesure de la duree de ECHO
    process(CLK, RST_N)
        variable DIST : natural;
    begin
        if RST_N = '0' then
            TRIG        <= '0';
            DIST_CM     <= (others => '0');
            CPT_PERIODE <= 0;
            CPT_ECHO    <= 0;
            ETAT        <= ATTENTE_PERIODE;

        elsif rising_edge(CLK) then

            -- Compteur de la periode de mesure
            if CPT_PERIODE = NB_PERIODE-1 then
                CPT_PERIODE <= 0;
            else
                CPT_PERIODE <= CPT_PERIODE + 1;
            end if;

            -- Impulsion TRIG au debut de chaque periode
            if CPT_PERIODE < NB_TRIG then
                TRIG <= '1';
            else
                TRIG <= '0';
            end if;

            -- Debut d'une nouvelle mesure
            if CPT_PERIODE = 0 then
                CPT_ECHO <= 0;
                ETAT     <= ATTENTE_ECHO;

            -- Fin de la periode sans mesure valide terminee
            elsif CPT_PERIODE = NB_PERIODE-1 then
                if ETAT /= ATTENTE_PERIODE then
                    DIST_CM <= STD_LOGIC_VECTOR(to_unsigned(HORS_PLAGE, DIST_CM'length));
                end if;
                ETAT <= ATTENTE_PERIODE;

            -- Mesure apres la fin du TRIG
            elsif CPT_PERIODE >= NB_TRIG then
                case ETAT is

                    when ATTENTE_ECHO =>
                        -- Debut du signal ECHO
                        if ECHO_SYNC = '1' then
                            CPT_ECHO <= 1;
                            ETAT     <= MESURE_ECHO;
                        end if;

                    when MESURE_ECHO =>
                        if ECHO_SYNC = '1' then
                            -- ECHO trop long : absence d'obstacle
                            if CPT_ECHO = LIMITE_MESURE_INVALIDE-1 then
                                DIST_CM <= STD_LOGIC_VECTOR(to_unsigned(HORS_PLAGE, DIST_CM'length));
                                ETAT    <= ATTENTE_PERIODE;
                            else
                                CPT_ECHO <= CPT_ECHO + 1;
                            end if;
                        else
                            -- d = v*t/2 avec la vitesse du son configuree
                            -- Conversion en cm et arrondi au cm le plus proche
                            DIST := (CPT_ECHO + NB_CM/2) / NB_CM;

                            if DIST >= DIST_MIN_CM and DIST <= DIST_MAX_CM then
                                DIST_CM <= STD_LOGIC_VECTOR(to_unsigned(DIST, DIST_CM'length));
                            else
                                DIST_CM <= STD_LOGIC_VECTOR(to_unsigned(HORS_PLAGE, DIST_CM'length));
                            end if;

                            ETAT <= ATTENTE_PERIODE;
                        end if;

                    when ATTENTE_PERIODE =>
                        -- Conservation de la distance jusqu'a la prochaine mesure
                        null;

                end case;
            end if;
        end if;
    end process;

end Behavioral;
