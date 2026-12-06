library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TB_TELEMETRE_US_HC_SR04 is
end TB_TELEMETRE_US_HC_SR04;

architecture Behavioral of TB_TELEMETRE_US_HC_SR04 is

    -- Constante pour l'horloge de 50 MHz
    constant T_CLK : time := 20 ns;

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
            wait for T_CLK/2;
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
                assert now - DEBUT_TRIG = 60 ms
                    report "Erreur : periode TRIG differente de 60 ms"
                    severity failure;
            end if;

            DEBUT_TRIG := now;
            PREMIER_TRIG := false;

            wait until TRIG = '0';
            assert now - DEBUT_TRIG = 10 us
                report "Erreur : duree TRIG differente de 10 us"
                severity failure;
        end procedure;

        -- Simulation d'un retour ECHO du capteur
        procedure TEST_DISTANCE(DUREE_ECHO : in time; DIST_ATTENDUE : in integer) is
        begin
            ATTENDRE_TRIG;

            -- Le capteur attend environ 2 ms avant le retour ECHO
            wait for 2 ms;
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
        TEST_DISTANCE(2941176 ns, 50);

        -- Test 3 : distance de 100 cm
        TEST_DISTANCE(5882353 ns, 100);

        -- Test 4 : distance maximale de 400 cm
        TEST_DISTANCE(23529412 ns, 400);

        -- Test 5 : absence d'obstacle (ECHO de 40 ms)
        TEST_DISTANCE(40 ms, 1023);

        -- Test 6 : distance minimale de 2 cm
        TEST_DISTANCE(117647 ns, 2);

        -- Test 7 : aucun signal ECHO apres une mesure valide
        ATTENDRE_TRIG;
        wait until TRIG = '1';
        wait for T_CLK;

        assert DIST_CM = "1111111111"
            report "Erreur : absence de signal ECHO" severity failure;

        report "Test OK : absence de signal ECHO" severity note;

        -- Test 8 : reset pendant le TRIG suivant
        wait for 1 us;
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
