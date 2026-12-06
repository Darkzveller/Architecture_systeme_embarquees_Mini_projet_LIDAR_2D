library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TELEMETRE_US_HC_SR04 is
    Port (
        CLK     : in  STD_LOGIC;                      -- Horloge 50 MHz
        RST_N   : in  STD_LOGIC;                      -- Reset actif a 0
        TRIG    : out STD_LOGIC;                      -- Commande du capteur
        ECHO    : in  STD_LOGIC;                      -- Retour du capteur
        DIST_CM : out STD_LOGIC_VECTOR(9 downto 0)    -- Distance en cm
    );
end TELEMETRE_US_HC_SR04;

architecture Behavioral of TELEMETRE_US_HC_SR04 is

    -- Constantes pour une horloge de 50 MHz (20 ns)
    constant NB_TRIG    : integer := 500;       -- 10 us
    constant NB_PERIODE : integer := 3000000;   -- 60 ms
    constant NB_MAX_ECHO: integer := 2000000;   -- 40 ms
    constant NB_CM      : integer := 2941;      -- Nombre de cycles pour 1 cm
    constant HORS_PLAGE : integer := 1023;      -- Pas de distance valide

    -- Etats de la mesure
    type ETAT_TYPE is (ATTENTE_ECHO, MESURE_ECHO, ATTENTE_PERIODE);
    signal ETAT : ETAT_TYPE;

    -- Compteurs
    signal CPT_PERIODE : integer range 0 to NB_PERIODE-1;
    signal CPT_ECHO    : integer range 0 to NB_MAX_ECHO;

    -- Synchronisation de l'entree ECHO avec l'horloge
    signal ECHO_META : STD_LOGIC;
    signal ECHO_SYNC : STD_LOGIC;

begin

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
        variable DIST : integer range 0 to 1023;
    begin
        if RST_N = '0' then
            TRIG        <= '0';
            DIST_CM     <= (others => '0');
            CPT_PERIODE <= 0;
            CPT_ECHO    <= 0;
            ETAT        <= ATTENTE_PERIODE;

        elsif rising_edge(CLK) then

            -- Compteur de la periode de mesure (60 ms)
            if CPT_PERIODE = NB_PERIODE-1 then
                CPT_PERIODE <= 0;
            else
                CPT_PERIODE <= CPT_PERIODE + 1;
            end if;

            -- Impulsion TRIG de 10 us toutes les 60 ms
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
                    DIST_CM <= STD_LOGIC_VECTOR(to_unsigned(HORS_PLAGE, 10));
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
                            if CPT_ECHO = NB_MAX_ECHO-1 then
                                DIST_CM <= STD_LOGIC_VECTOR(to_unsigned(HORS_PLAGE, 10));
                                ETAT    <= ATTENTE_PERIODE;
                            else
                                CPT_ECHO <= CPT_ECHO + 1;
                            end if;
                        else
                            -- d = v*t/2 avec v = 340 m/s
                            -- Conversion en cm et arrondi au cm le plus proche
                            DIST := (CPT_ECHO + NB_CM/2) / NB_CM;

                            if DIST >= 2 and DIST <= 400 then
                                DIST_CM <= STD_LOGIC_VECTOR(to_unsigned(DIST, 10));
                            else
                                DIST_CM <= STD_LOGIC_VECTOR(to_unsigned(HORS_PLAGE, 10));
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
