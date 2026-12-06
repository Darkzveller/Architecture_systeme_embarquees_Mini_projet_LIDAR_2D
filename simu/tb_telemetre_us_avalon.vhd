library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TB_TELEMETRE_US_AVALON is
end TB_TELEMETRE_US_AVALON;

architecture Behavioral of TB_TELEMETRE_US_AVALON is

    -- Parametres du capteur et de l'horloge
    constant F_CLK_KHZ         : positive := 50_000;
    constant DUREE_TRIG_US     : positive := 10;
    constant PERIODE_MESURE_MS : positive := 60;
    constant DUREE_INVALIDE_MS : positive := 40;
    constant VITESSE_SON       : positive := 340;
    constant DIST_MIN_CM       : natural  := 2;
    constant DIST_MAX_CM       : positive := 400;
    constant DUREE_MOYENNE_MS  : positive := 250;
    constant FILTRE_ACTIF      : boolean  := false;

    constant T_CLK : time := 1 ms / F_CLK_KHZ;
    constant T_TRIG : time := ((F_CLK_KHZ * DUREE_TRIG_US + 999)/1000) * T_CLK;
    constant T_PERIODE : time := F_CLK_KHZ * PERIODE_MESURE_MS * T_CLK;
    constant HORS_PLAGE : integer := 2**10 - 1;
    constant DELAI_ECHO : time := 2 ms;

    -- Calcul de la duree ECHO a partir de la distance en cm
    function CALCUL_DUREE_ECHO(DISTANCE : natural) return time is
    begin
        return (DISTANCE * 20 ms) / VITESSE_SON;
    end function;

    -- Signaux de test
    signal CLK        : STD_LOGIC := '0';
    signal RST_N      : STD_LOGIC := '0';
    signal TRIG       : STD_LOGIC;
    signal ECHO       : STD_LOGIC := '0';
    signal DIST_CM    : STD_LOGIC_VECTOR(9 downto 0);
    signal READ_N     : STD_LOGIC := '1';
    signal CHIPSELECT : STD_LOGIC := '0';
    signal READDATA   : STD_LOGIC_VECTOR(31 downto 0);

    signal FIN_SIMULATION : boolean := false;

begin

    -- Instanciation du composant a tester
    UUT : entity work.TELEMETRE_US_AVALON(Behavioral)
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
            CLK        => CLK,
            RST_N      => RST_N,
            TRIG       => TRIG,
            ECHO       => ECHO,
            DIST_CM    => DIST_CM,
            READ_N     => READ_N,
            CHIPSELECT => CHIPSELECT,
            READDATA   => READDATA
        );

    -- Generation de l'horloge
    process
    begin
        while not FIN_SIMULATION loop
            CLK <= '0';
            wait for T_CLK/2;
            CLK <= '1';
            wait for T_CLK - T_CLK/2;
        end loop;
        CLK <= '0';
        wait;
    end process;

    -- Stimulus
    process
        variable DEBUT_TRIG : time := 0 ns;
        variable PREMIER_TRIG : boolean := true;
        variable DIST_PRECEDENTE : natural := 0;

        -- Attente du TRIG et verification de ses temps
        procedure ATTENDRE_TRIG is
        begin
            wait until TRIG = '1' for T_PERIODE + T_CLK;
            assert TRIG = '1'
                report "Erreur : absence de TRIG" severity failure;

            if not PREMIER_TRIG then
                assert now - DEBUT_TRIG = T_PERIODE
                    report "Erreur : periode TRIG incorrecte" severity failure;
            end if;
            DEBUT_TRIG := now;
            PREMIER_TRIG := false;

            wait until TRIG = '0' for T_TRIG + T_CLK;
            assert TRIG = '0' and now - DEBUT_TRIG = T_TRIG
                report "Erreur : duree TRIG incorrecte" severity failure;
        end procedure;

        -- Verification d'une combinaison de signaux Avalon
        procedure TEST_LECTURE(SELECTION : in STD_LOGIC;
                               LECTURE_N : in STD_LOGIC;
                               DIST_ATTENDUE : in natural) is
            variable DATA_ATTENDUE : STD_LOGIC_VECTOR(31 downto 0);
        begin
            CHIPSELECT <= SELECTION;
            READ_N <= LECTURE_N;

            -- Lecture combinatoire : pas besoin d'attendre un front de CLK
            wait for 1 ns;

            if SELECTION = '1' and LECTURE_N = '0' then
                DATA_ATTENDUE := STD_LOGIC_VECTOR(to_unsigned(DIST_ATTENDUE, 32));
            else
                DATA_ATTENDUE := (others => '0');
            end if;

            assert READDATA = DATA_ATTENDUE
                report "Erreur Avalon : CHIPSELECT = " & STD_LOGIC'image(SELECTION)
                     & ", READ_N = " & STD_LOGIC'image(LECTURE_N)
                     & ", distance = " & integer'image(DIST_ATTENDUE)
                severity failure;

            -- La sortie LED doit rester independante du bus Avalon
            assert DIST_CM = STD_LOGIC_VECTOR(to_unsigned(DIST_ATTENDUE, 10))
                report "Erreur : DIST_CM modifiee ou incorrecte" severity failure;

            -- Maintien pour faciliter la lecture du chronogramme
            wait for 10*T_CLK - 1 ns;
        end procedure;

        -- Test des quatre combinaisons de READ_N et CHIPSELECT
        procedure TEST_AVALON(DIST_ATTENDUE : in natural) is
        begin
            TEST_LECTURE('0', '1', DIST_ATTENDUE);
            TEST_LECTURE('0', '0', DIST_ATTENDUE);
            TEST_LECTURE('1', '1', DIST_ATTENDUE);
            TEST_LECTURE('1', '0', DIST_ATTENDUE);

            -- On laisse la lecture active pour observer les prochaines mesures
            report "Test Avalon OK : DIST_CM = " & integer'image(DIST_ATTENDUE)
                severity note;
        end procedure;

        -- Simulation d'un retour ECHO du capteur
        procedure TEST_DISTANCE(DUREE_ECHO : in time; DIST_ATTENDUE : in natural) is
        begin
            ATTENDRE_TRIG;

            wait for DELAI_ECHO;
            ECHO <= '1';
            wait for DUREE_ECHO/2;

            -- Pendant le comptage, la lecture doit retourner l'ancienne distance
            assert DIST_CM = STD_LOGIC_VECTOR(to_unsigned(DIST_PRECEDENTE, 10))
               and READDATA = STD_LOGIC_VECTOR(to_unsigned(DIST_PRECEDENTE, 32))
                report "Erreur : distance modifiee pendant la mesure ECHO" severity failure;

            wait for DUREE_ECHO - DUREE_ECHO/2;
            ECHO <= '0';

            -- Attente de la synchronisation et du calcul
            wait for 5*T_CLK;
            TEST_AVALON(DIST_ATTENDUE);
            DIST_PRECEDENTE := DIST_ATTENDUE;
        end procedure;

    begin

        -- Test 1 : Reset et lecture de la distance initiale
        RST_N <= '0';
        ECHO  <= '0';
        wait for 100 ns;

        assert TRIG = '0' and DIST_CM = "0000000000"
            report "Erreur : reset initial" severity failure;
        TEST_AVALON(0);
        RST_N <= '1';

        -- Test 2 : distance de 50 cm
        TEST_DISTANCE(CALCUL_DUREE_ECHO(50), 50);

        -- Test 3 : distance de 100 cm
        TEST_DISTANCE(CALCUL_DUREE_ECHO(100), 100);

        -- Test 4 : distance maximale
        TEST_DISTANCE(CALCUL_DUREE_ECHO(DIST_MAX_CM), DIST_MAX_CM);

        -- Test 5 : absence d'obstacle (ECHO trop long)
        TEST_DISTANCE(DUREE_INVALIDE_MS * 1 ms, HORS_PLAGE);

        -- Test 6 : distance minimale
        TEST_DISTANCE(CALCUL_DUREE_ECHO(DIST_MIN_CM), DIST_MIN_CM);

        -- Test 7 : aucun signal ECHO apres une mesure valide
        ATTENDRE_TRIG;
        wait until TRIG = '1' for T_PERIODE + T_CLK;
        assert TRIG = '1' and now - DEBUT_TRIG = T_PERIODE
            report "Erreur : periode TRIG sans ECHO incorrecte" severity failure;
        wait for T_CLK;
        TEST_AVALON(HORS_PLAGE);
        report "Test OK : absence de signal ECHO" severity note;

        -- Test 8 : reset pendant le TRIG suivant
        assert TRIG = '1'
            report "Erreur : TRIG non actif avant le reset" severity failure;
        RST_N <= '0';
        wait for 2*T_CLK;
        assert TRIG = '0' and DIST_CM = "0000000000"
            report "Erreur : reset pendant le TRIG" severity failure;
        TEST_AVALON(0);

        -- Fin simulation
        CHIPSELECT <= '0';
        READ_N <= '1';
        report "Tous les tests Avalon sont termines" severity note;
        FIN_SIMULATION <= true;
        wait;

    end process;

end Behavioral;
