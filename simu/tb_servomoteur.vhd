library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TB_SERVOMOTEUR is
end entity;

architecture Test of TB_SERVOMOTEUR is
    signal CLK       : STD_LOGIC := '0';
    signal RESET_N   : STD_LOGIC := '0';
    signal POSITION  : STD_LOGIC_VECTOR(9 downto 0) := (others => '0');
    signal COMMANDE  : STD_LOGIC;
    signal TERMINE   : boolean := false;
begin
    UUT : entity work.SERVOMOTEUR(Behavioral)
        port map (CLK => CLK, RESET_N => RESET_N,
                  POSITION => POSITION, COMMANDE => COMMANDE);

    HORLOGE : process
    begin
        while not TERMINE loop
            CLK <= '0'; wait for 10 ns;
            CLK <= '1'; wait for 10 ns;
        end loop;
        CLK <= '0';
        wait;
    end process;

    STIMULI : process
        -- Appeler au front montant de COMMANDE. Modifier la position
        -- en cours d'impulsion ne doit pas changer la trame actuelle.
        procedure VERIFIER_TRAME(ANGLE_ACTUEL : natural;
                                 LARGEUR_ATTENDUE : time;
                                 POSITION_SUIVANTE : natural) is
            variable DEBUT : time := now;
        begin
            wait for 100 us;
            POSITION <= std_logic_vector(to_unsigned(POSITION_SUIVANTE, 10));
            wait until COMMANDE = '0' for 3 ms;
            assert COMMANDE = '0' and now-DEBUT = LARGEUR_ATTENDUE
                report "Largeur incorrecte a " & integer'image(ANGLE_ACTUEL)
                severity failure;
            report "OK position " & integer'image(ANGLE_ACTUEL) &
                   " : largeur " & time'image(now-DEBUT) severity note;
            wait until COMMANDE = '1' for 21 ms;
            assert COMMANDE = '1' and now-DEBUT = 20 ms
                report "Periode PWM incorrecte" severity failure;
        end procedure;
    begin
        wait for 100 ns;
        assert COMMANDE = '0' report "Reset incorrect" severity failure;
        RESET_N <= '1';
        wait until COMMANDE = '1' for 21 ms;
        assert COMMANDE = '1' report "Pas de PWM" severity failure;

        VERIFIER_TRAME(0,   1 ms,    45);
        VERIFIER_TRAME(45,  1250 us, 90);
        VERIFIER_TRAME(90,  1500 us, 135);
        VERIFIER_TRAME(135, 1750 us, 180);
        VERIFIER_TRAME(180, 2 ms,    1023);
        VERIFIER_TRAME(1023, 2 ms,   1);
        VERIFIER_TRAME(1,   1005560 ns, 90);
        VERIFIER_TRAME(90,  1500 us, 90);

        -- Reset pendant une impulsion, puis reprise a 0 degre.
        wait for 100 us;
        RESET_N <= '0';
        POSITION <= (others => '0');
        wait for 100 ns;
        assert COMMANDE = '0' report "Reset en cours de PWM incorrect" severity failure;
        RESET_N <= '1';
        wait until COMMANDE = '1' for 21 ms;
        assert COMMANDE = '1' report "Pas de reprise du PWM" severity failure;
        VERIFIER_TRAME(0, 1 ms, 0);

        report "FIN : toutes les verifications sont passees" severity note;
        TERMINE <= true;
        wait;
    end process;
end architecture Test;
