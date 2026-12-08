-- Banc de test auto-verifiant : horloge reelle de 50 MHz, PWM de 20 ms.
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TB_EXTENSION_SERVO_AVALON is
end entity TB_EXTENSION_SERVO_AVALON;

architecture Test of TB_EXTENSION_SERVO_AVALON is
    signal CLK        : STD_LOGIC := '0';
    signal RESET_N    : STD_LOGIC := '0';
    signal CHIPSELECT : STD_LOGIC := '0';
    signal WRITE_N    : STD_LOGIC := '1';
    signal WRITEDATA  : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
    signal COMMANDE   : STD_LOGIC;
    signal TERMINE    : boolean := false;
begin
    UUT : entity work.EXTENSION_SERVO_AVALON(Behavioral)
        port map (
            CLK => CLK, RESET_N => RESET_N,
            CHIPSELECT => CHIPSELECT, WRITE_N => WRITE_N,
            WRITEDATA => WRITEDATA, COMMANDE => COMMANDE
        );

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
        -- Transaction stable autour d'un front montant, attente Avalon = 0.
        procedure ECRIRE(DONNEE : STD_LOGIC_VECTOR(31 downto 0);
                         CS : STD_LOGIC; WN : STD_LOGIC) is
        begin
            wait until falling_edge(CLK);
            WRITEDATA <= DONNEE;
            CHIPSELECT <= CS;
            WRITE_N <= WN;
            wait until rising_edge(CLK);
            wait until falling_edge(CLK);
            CHIPSELECT <= '0';
            WRITE_N <= '1';
        end procedure;

        -- Appeler au front montant PWM. Ecriture en cours d'impulsion :
        -- elle ne doit pas modifier la largeur de la trame deja commencee.
        procedure VERIFIER_TRAME(NOM : string; LARGEUR : time;
                                 DONNEE : STD_LOGIC_VECTOR(31 downto 0);
                                 CS : STD_LOGIC; WN : STD_LOGIC) is
            variable DEBUT : time := now;
        begin
            wait for 100 us;
            ECRIRE(DONNEE, CS, WN);
            wait until COMMANDE = '0' for 3 ms;
            assert COMMANDE = '0' and now - DEBUT = LARGEUR
                report "ECHEC largeur : " & NOM severity failure;
            report "OK " & NOM & " : " & time'image(now - DEBUT) severity note;
            wait until COMMANDE = '1' for 21 ms;
            assert COMMANDE = '1' and now - DEBUT = 20 ms
                report "ECHEC periode PWM : " & NOM severity failure;
        end procedure;
    begin
        wait for 100 ns;
        assert COMMANDE = '0' report "ECHEC reset initial" severity failure;
        -- Meme une transaction valide ne doit pas ecrire pendant le reset.
        ECRIRE(x"000000B4", '1', '0');
        assert COMMANDE = '0' report "ECHEC priorite reset" severity failure;
        RESET_N <= '1';
        wait until COMMANDE = '1' for 21 ms;
        assert COMMANDE = '1' report "ECHEC demarrage PWM" severity failure;

        -- Chaque appel teste la trame courante et prepare la suivante.
        VERIFIER_TRAME("reset, 0 degre",             1 ms, x"0000002D", '1', '0');
        VERIFIER_TRAME("ecriture 45 degres",      1250 us, x"0000005A", '1', '0');
        VERIFIER_TRAME("ecriture 90 degres",      1500 us, x"000000B4", '0', '0');
        VERIFIER_TRAME("CHIPSELECT=0 ignore",     1500 us, x"00000000", '1', '1');
        VERIFIER_TRAME("WRITE_N=1 ignore",        1500 us, x"00000000", '0', '1');
        VERIFIER_TRAME("repos, consigne conservee",1500 us, x"00000087", '1', '0');
        VERIFIER_TRAME("ecriture 135 degres",     1750 us, x"000000B4", '1', '0');
        VERIFIER_TRAME("ecriture 180 degres",        2 ms, x"000003FF", '1', '0');
        VERIFIER_TRAME("saturation 1023",            2 ms, x"00000400", '1', '0');
        VERIFIER_TRAME("saturation 1024 sans troncature", 2 ms, x"FFFFFFFF", '1', '0');
        VERIFIER_TRAME("saturation 32 bits",         2 ms, x"00000001", '1', '0');
        VERIFIER_TRAME("ecriture 1 degre",    1005560 ns, x"0000005A", '1', '0');
        VERIFIER_TRAME("retour 90 degres",        1500 us, x"0000005A", '0', '1');

        -- Reset asynchrone pendant une impulsion active.
        wait for 100 us;
        RESET_N <= '0';
        wait for 100 ns;
        assert COMMANDE = '0' report "ECHEC reset en cours de PWM" severity failure;
        RESET_N <= '1';
        wait until COMMANDE = '1' for 21 ms;
        assert COMMANDE = '1' report "ECHEC reprise PWM" severity failure;
        VERIFIER_TRAME("reprise a 0 degre", 1 ms, x"00000000", '0', '1');
        report "FIN : toutes les verifications EXTENSION_SERVO_AVALON sont passees" severity note;
        TERMINE <= true;
        wait;
    end process;
end architecture Test;
