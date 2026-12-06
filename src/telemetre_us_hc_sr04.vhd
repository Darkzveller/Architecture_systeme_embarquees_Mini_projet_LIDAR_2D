-- SevenSeg.vhd : encodeur sept segments fourni
-- Segout(0) = A, ..., Segout(6) = G
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity SEVEN_SEG is
    port ( Data   : in  std_logic_vector(3 downto 0);
           Pol    : in  std_logic;
           Segout : out std_logic_vector(0 to 6) );
end entity SEVEN_SEG;

architecture COMB of SEVEN_SEG is
    signal segments : std_logic_vector(0 to 6);
begin
    with Data select
        segments <= "1111110" when "0000", -- 0
                    "0110000" when "0001", -- 1
                    "1101101" when "0010", -- 2
                    "1111001" when "0011", -- 3
                    "0110011" when "0100", -- 4
                    "1011011" when "0101", -- 5
                    "1011111" when "0110", -- 6
                    "1110000" when "0111", -- 7
                    "1111111" when "1000", -- 8
                    "1111011" when "1001", -- 9
                    "1110111" when "1010", -- A
                    "0011111" when "1011", -- b
                    "1001110" when "1100", -- C
                    "0111101" when "1101", -- d
                    "1001111" when "1110", -- E
                    "1000111" when "1111", -- F
                    "0000000" when others;

    process(segments, Pol)
    begin
        if Pol = '1' then
            Segout <= segments;
        else
            Segout <= not segments;
        end if;
    end process;
end architecture COMB;

-- Telemetre ultrason et affichage decimal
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
        DIST_MAX_CM         : positive := 400;    -- Distance maximale en cm
        DUREE_MOYENNE_MS    : positive := 250    -- Fenetre de moyenne en ms
    );
    Port (
        CLK     : in  STD_LOGIC;                      -- Horloge systeme
        RST_N   : in  STD_LOGIC;                      -- Reset actif a 0
        TRIG    : out STD_LOGIC;                      -- Commande du capteur
        ECHO    : in  STD_LOGIC;                      -- Retour du capteur
        DIST_CM : out STD_LOGIC_VECTOR(9 downto 0);   -- Distance en cm (LED)
        HEX0    : out STD_LOGIC_VECTOR(0 to 7);       -- Unites
        HEX1    : out STD_LOGIC_VECTOR(0 to 7);       -- Dizaines
        HEX2    : out STD_LOGIC_VECTOR(0 to 7)        -- Centaines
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

    -- Calcul des constantes du filtre moyenneur
    constant NB_MOYENNE : integer := F_CLK_KHZ * DUREE_MOYENNE_MS;
    -- Marge d'une mesure car les retours ECHO ne sont pas equidistants
    constant NB_MESURES_MAX : integer :=
        (DUREE_MOYENNE_MS + PERIODE_MESURE_MS - 1) / PERIODE_MESURE_MS + 1;
    constant SOMME_MAX : integer := NB_MESURES_MAX * DIST_MAX_CM;

    -- Etats de la mesure
    type ETAT_TYPE is (ATTENTE_ECHO, MESURE_ECHO, ATTENTE_PERIODE);
    signal ETAT : ETAT_TYPE;

    -- Compteurs
    signal CPT_PERIODE : integer range 0 to NB_PERIODE-1;
    signal CPT_ECHO    : integer range 0 to LIMITE_MESURE_INVALIDE;

    -- Synchronisation de l'entree ECHO avec l'horloge
    signal ECHO_META : STD_LOGIC;
    signal ECHO_SYNC : STD_LOGIC;

    -- Distance brute et impulsion de validation (un cycle par mesure valide)
    signal DISTANCE_BRUTE : integer range 0 to HORS_PLAGE;
    signal MESURE_VALIDE  : STD_LOGIC;

    -- Compteurs et accumulateur du filtre moyenneur
    signal CPT_MOYENNE : integer range 0 to NB_MOYENNE-1;
    signal CPT_MESURES : integer range 0 to NB_MESURES_MAX;
    signal SOMME_DIST  : integer range 0 to SOMME_MAX;

    -- Division sequentielle pour limiter la logique combinatoire
    signal DIVISION_EN_COURS : STD_LOGIC;
    signal RESTE_DIVISION : integer range 0 to SOMME_MAX + NB_MESURES_MAX/2;
    signal DIVISEUR       : integer range 1 to NB_MESURES_MAX;
    signal QUOTIENT       : integer range 0 to DIST_MAX_CM;

    -- Distance moyenne memorisee, commune aux LED et aux afficheurs
    signal DISTANCE_CM : integer range 0 to HORS_PLAGE;

    -- Chiffres decimaux codes sur 4 bits
    signal UNITES    : STD_LOGIC_VECTOR(3 downto 0);
    signal DIZAINES  : STD_LOGIC_VECTOR(3 downto 0);
    signal CENTAINES : STD_LOGIC_VECTOR(3 downto 0);

    -- Sorties des trois encodeurs (A, B, C, D, E, F, G)
    signal SEG_UNITES    : STD_LOGIC_VECTOR(0 to 6);
    signal SEG_DIZAINES  : STD_LOGIC_VECTOR(0 to 6);
    signal SEG_CENTAINES : STD_LOGIC_VECTOR(0 to 6);

begin

    assert NB_CM > 0 and LIMITE_MESURE_INVALIDE > 1
        report "Erreur : parametres de comptage invalides" severity failure;
    assert NB_TRIG < NB_PERIODE and DUREE_INVALIDE_MS < PERIODE_MESURE_MS
        report "Erreur : temporisations incompatibles" severity failure;
    assert DIST_MIN_CM <= DIST_MAX_CM and DIST_MAX_CM < HORS_PLAGE
        report "Erreur : plage de mesure incompatible avec la sortie" severity failure;

    assert NB_MOYENNE > DIST_MAX_CM + 2
        report "Erreur : fenetre de moyenne trop courte" severity failure;

    -- Affichage binaire sur les LED (distance moyenne)
    DIST_CM <= STD_LOGIC_VECTOR(to_unsigned(DISTANCE_CM, DIST_CM'length));

    -- Decomposition de la distance en trois chiffres decimaux
    UNITES    <= STD_LOGIC_VECTOR(to_unsigned(DISTANCE_CM mod 10, 4));
    DIZAINES  <= STD_LOGIC_VECTOR(to_unsigned((DISTANCE_CM / 10) mod 10, 4));
    CENTAINES <= STD_LOGIC_VECTOR(to_unsigned((DISTANCE_CM / 100) mod 10, 4));

    -- Les afficheurs de la DE10-Lite sont actifs a 0
    U_HEX0 : entity work.SEVEN_SEG(COMB)
        port map(Data => UNITES, Pol => '0', Segout => SEG_UNITES);

    U_HEX1 : entity work.SEVEN_SEG(COMB)
        port map(Data => DIZAINES, Pol => '0', Segout => SEG_DIZAINES);

    U_HEX2 : entity work.SEVEN_SEG(COMB)
        port map(Data => CENTAINES, Pol => '0', Segout => SEG_CENTAINES);

    -- Le bit 7 correspond au point decimal : toujours eteint (1)
    -- Mesure invalide ou non affichable sur 3 chiffres : trois tirets
    -- "11111101" : seul le segment G est allume (actif a 0)
    HEX0 <= SEG_UNITES & '1' when DISTANCE_CM /= HORS_PLAGE and DISTANCE_CM <= 999 else "11111101";
    HEX1 <= SEG_DIZAINES & '1' when DISTANCE_CM /= HORS_PLAGE and DISTANCE_CM <= 999 else "11111101";
    HEX2 <= SEG_CENTAINES & '1' when DISTANCE_CM /= HORS_PLAGE and DISTANCE_CM <= 999 else "11111101";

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
            DISTANCE_BRUTE <= 0;
            MESURE_VALIDE  <= '0';
            CPT_PERIODE <= 0;
            CPT_ECHO    <= 0;
            ETAT        <= ATTENTE_PERIODE;

        elsif rising_edge(CLK) then

            -- Impulsion de validation uniquement a la fin d'une mesure valide
            MESURE_VALIDE <= '0';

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
                    DISTANCE_BRUTE <= HORS_PLAGE;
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
                                DISTANCE_BRUTE <= HORS_PLAGE;
                                ETAT    <= ATTENTE_PERIODE;
                            else
                                CPT_ECHO <= CPT_ECHO + 1;
                            end if;
                        else
                            -- d = v*t/2 avec la vitesse du son configuree
                            -- Conversion en cm et arrondi au cm le plus proche
                            DIST := (CPT_ECHO + NB_CM/2) / NB_CM;

                            if DIST >= DIST_MIN_CM and DIST <= DIST_MAX_CM then
                                DISTANCE_BRUTE <= DIST;
                                MESURE_VALIDE  <= '1';
                            else
                                DISTANCE_BRUTE <= HORS_PLAGE;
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

    -- Filtre moyenneur : une nouvelle moyenne toutes les DUREE_MOYENNE_MS
    process(CLK, RST_N)
        variable SOMME  : integer range 0 to SOMME_MAX;
        variable NOMBRE : integer range 0 to NB_MESURES_MAX;
    begin
        if RST_N = '0' then
            CPT_MOYENNE       <= 0;
            CPT_MESURES       <= 0;
            SOMME_DIST        <= 0;
            DISTANCE_CM       <= 0;
            DIVISION_EN_COURS <= '0';
            RESTE_DIVISION    <= 0;
            DIVISEUR          <= 1;
            QUOTIENT          <= 0;

        elsif rising_edge(CLK) then

            -- Accumulation des nouvelles mesures valides uniquement
            SOMME  := SOMME_DIST;
            NOMBRE := CPT_MESURES;

            if MESURE_VALIDE = '1' then
                SOMME  := SOMME + DISTANCE_BRUTE;
                NOMBRE := NOMBRE + 1;
            end if;

            -- Calcul de la moyenne par soustractions successives
            -- L'affichage reste stable pendant le calcul
            if DIVISION_EN_COURS = '1' then
                if RESTE_DIVISION >= DIVISEUR then
                    RESTE_DIVISION <= RESTE_DIVISION - DIVISEUR;
                    QUOTIENT <= QUOTIENT + 1;
                else
                    DISTANCE_CM <= QUOTIENT;
                    DIVISION_EN_COURS <= '0';
                end if;
            end if;

            -- Fin de la fenetre de moyenne (1 seconde par defaut)
            if CPT_MOYENNE = NB_MOYENNE-1 then
                CPT_MOYENNE <= 0;
                CPT_MESURES <= 0;
                SOMME_DIST  <= 0;

                if NOMBRE /= 0 then
                    -- Ajout de NOMBRE/2 pour arrondir au cm le plus proche
                    -- Moyenne = (SOMME + NOMBRE/2) / NOMBRE
                    RESTE_DIVISION <= SOMME + NOMBRE/2;
                    DIVISEUR <= NOMBRE;
                    QUOTIENT <= 0;
                    DIVISION_EN_COURS <= '1';
                else
                    -- Aucune mesure valide pendant toute la fenetre
                    DISTANCE_CM <= HORS_PLAGE;
                    DIVISION_EN_COURS <= '0';
                end if;

            else
                CPT_MOYENNE <= CPT_MOYENNE + 1;
                CPT_MESURES <= NOMBRE;
                SOMME_DIST  <= SOMME;
            end if;
        end if;
    end process;

end Behavioral;
