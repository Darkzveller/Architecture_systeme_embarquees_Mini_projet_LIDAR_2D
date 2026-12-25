library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TB_TELEMETRE_US_HC_SR04 is
end TB_TELEMETRE_US_HC_SR04;

architecture Behavioral of TB_TELEMETRE_US_HC_SR04 is

    -- Parametres du capteur et de l'horloge
    constant F_CLK_KHZ         : positive := 50_000;
    constant DUREE_TRIG_US     : positive := 10;
    constant PERIODE_MESURE_MS : positive := 60;
    constant DUREE_INVALIDE_MS : positive := 40;
    constant VITESSE_SON       : positive := 340;
    constant DIST_MIN_CM       : natural  := 2;
    constant DIST_MAX_CM       : positive := 400;

    constant T_CLK : time := 1 ms / F_CLK_KHZ;
    constant HORS_PLAGE : integer := 2**10 - 1;
    constant DELAI_ECHO : time := 2 ms;

    -- Calcul de la duree ECHO a partir de la distance en cm
    function CALCUL_DUREE_ECHO(DISTANCE : natural) return time is
    begin
        return (DISTANCE * 20 ms) / VITESSE_SON;
    end function;

    -- Signaux de test
    signal CLK     : STD_LOGIC := '0';
    signal RST_N   : STD_LOGIC := '0';
    signal TRIG    : STD_LOGIC;
    signal ECHO    : STD_LOGIC := '0';
    signal DIST_CM : STD_LOGIC_VECTOR(9 downto 0);

    signal FIN_SIMULATION : boolean := false;

begin

    -- Instanciation du composant a tester
    UUT : entity work.TELEMETRE_US_HC_SR04
        generic map(
            F_CLK_KHZ         => F_CLK_KHZ,
            DUREE_TRIG_US     => DUREE_TRIG_US,
            PERIODE_MESURE_MS => PERIODE_MESURE_MS,
            DUREE_INVALIDE_MS => DUREE_INVALIDE_MS,
            VITESSE_SON       => VITESSE_SON,
            DIST_MIN_CM       => DIST_MIN_CM,
            DIST_MAX_CM       => DIST_MAX_CM,
            FILTRE_ACTIF      => false -- Les tests portent sur la distance brute
        )
        port map(
            CLK     => CLK,
            RST_N   => RST_N,
            TRIG    => TRIG,
            ECHO    => ECHO,
            DIST_CM => DIST_CM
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

        -- Attente du TRIG et verification de ses temps
        procedure ATTENDRE_TRIG is
        begin
            wait until TRIG = '1';

            if not PREMIER_TRIG then
                assert now - DEBUT_TRIG = (F_CLK_KHZ * PERIODE_MESURE_MS) * T_CLK
                    report "Erreur : periode TRIG incorrecte"
                    severity failure;
            end if;

            DEBUT_TRIG := now;
            PREMIER_TRIG := false;

            wait until TRIG = '0';
            assert now - DEBUT_TRIG = ((F_CLK_KHZ * DUREE_TRIG_US + 999)/1000) * T_CLK
                report "Erreur : duree TRIG incorrecte"
                severity failure;
        end procedure;

        -- Simulation d'un retour ECHO du capteur
        procedure TEST_DISTANCE(DUREE_ECHO : in time; DIST_ATTENDUE : in integer) is
        begin
            ATTENDRE_TRIG;

            -- Le capteur attend environ 2 ms avant le retour ECHO
            wait for DELAI_ECHO;
            ECHO <= '1';
            wait for DUREE_ECHO;
            ECHO <= '0';

            -- Attente de la synchronisation et du calcul
            wait for 5*T_CLK;

            assert to_integer(unsigned(DIST_CM)) = DIST_ATTENDUE
                report "Erreur : distance attendue = " & integer'image(DIST_ATTENDUE)
                       & " cm, distance obtenue = " & integer'image(to_integer(unsigned(DIST_CM)))
                severity failure;

            report "Test OK : DIST_CM = " & integer'image(DIST_ATTENDUE)
                severity note;
        end procedure;

    begin

        -- Test 1 : Reset
        RST_N <= '0';
        ECHO  <= '0';
        wait for 100 ns;

        assert TRIG = '0' and DIST_CM = "0000000000"
            report "Erreur : reset initial" severity failure;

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
        wait until TRIG = '1';
        wait for T_CLK;

        assert to_integer(unsigned(DIST_CM)) = HORS_PLAGE
            report "Erreur : absence de signal ECHO" severity failure;

        report "Test OK : absence de signal ECHO" severity note;

        -- Test 8 : ECHO reste a 1 jusqu'a la periode suivante (pas d'obstacle).
        -- La fin de cette impulsion ne doit pas etre prise pour une distance
        wait until TRIG = '0';
        wait for DELAI_ECHO;
        ECHO <= '1';
        wait until TRIG = '1';
        wait for 20 ms;
        ECHO <= '0';
        wait until TRIG = '1';
        wait for T_CLK;

        assert to_integer(unsigned(DIST_CM)) = HORS_PLAGE
            report "Erreur : ancien ECHO pris pour une distance" severity failure;

        report "Test OK : ECHO prolonge ignore" severity note;

        -- Test 9 : reset pendant le TRIG suivant
        wait for (DUREE_TRIG_US * 1 us)/4;
        RST_N <= '0';
        wait for 2*T_CLK;

        assert TRIG = '0' and DIST_CM = "0000000000"
            report "Erreur : reset pendant le TRIG" severity failure;

        -- Fin simulation
        report "Tous les tests sont termines" severity note;
        FIN_SIMULATION <= true;
        wait;

    end process;

end Behavioral;
