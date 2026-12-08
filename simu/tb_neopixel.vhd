library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity TB_NEOPIXEL is end TB_NEOPIXEL;
architecture Test of TB_NEOPIXEL is
    constant NB_LED : positive := 12;
    constant NB_BITS : positive := 24*NB_LED;
    constant TRAME_A : std_logic_vector(NB_BITS-1 downto 0) :=
        x"008000" & x"400000" & x"000020" & x"123456" & x"ABCDEF" & x"000000" &
        x"FFFFFF" & x"555555" & x"AAAAAA" & x"010203" & x"804020" & x"000001";
    constant TRAME_B : std_logic_vector(NB_BITS-1 downto 0) := (others => '0');
    signal CLK : std_logic := '0';
    signal RESET_N, START : std_logic := '0';
    signal COULEURS : std_logic_vector(NB_BITS-1 downto 0) := TRAME_A;
    signal DATA_OUT, BUSY : std_logic;
    signal FIN : boolean := false;
    signal TRAMES_OK : natural := 0;
begin
    CLK <= not CLK after 10 ns when not FIN else '0';
    UUT : entity work.NEOPIXEL(Behavioral)
        port map (CLK => CLK, RESET_N => RESET_N, COULEURS => COULEURS,
                  START => START, DATA_OUT => DATA_OUT, BUSY => BUSY);
    stimulus : process
        procedure lancer is
        begin
            wait until falling_edge(CLK); START <= '1';
            wait until falling_edge(CLK); START <= '0';
        end procedure;
    begin
        wait for 100 ns; RESET_N <= '1';
        wait until BUSY = '0';
        lancer;
        -- Modification des entrees et commande parasite pendant BUSY.
        wait for 10 us; COULEURS <= TRAME_B; lancer;
        wait until BUSY = '0';
        lancer;
        wait until BUSY = '0';
        wait for 1 ns;
        assert TRAMES_OK = 2 report "Nombre de trames incorrect" severity failure;
        -- Reset pendant une troisieme trame : DATA_OUT doit revenir a zero.
        lancer; wait for 40 ns; RESET_N <= '0'; wait for 1 ns;
        assert DATA_OUT = '0' and BUSY = '1' report "Reset incorrect" severity failure;
        wait for 100 ns; RESET_N <= '1'; wait until BUSY = '0';
        report "TB_NEOPIXEL : tous les tests OK" severity note;
        FIN <= true; wait;
    end process;
    moniteur : process
        variable DEBUT, FIN_HAUT, PRECEDENT : time;
        variable ATTENDU : std_logic_vector(NB_BITS-1 downto 0);
    begin
        for N in 0 to 1 loop
            if N = 0 then ATTENDU := TRAME_A; else ATTENDU := TRAME_B; end if;
            for I in NB_BITS-1 downto 0 loop
                wait until rising_edge(DATA_OUT); DEBUT := now;
                if I /= NB_BITS-1 then
                    assert DEBUT-PRECEDENT = 1240 ns report "Periode bit incorrecte" severity failure;
                end if;
                wait until falling_edge(DATA_OUT); FIN_HAUT := now;
                if ATTENDU(I) = '1' then
                    assert FIN_HAUT-DEBUT = 760 ns report "Bit 1 incorrect" severity failure;
                else
                    assert FIN_HAUT-DEBUT = 360 ns report "Bit 0 incorrect" severity failure;
                end if;
                PRECEDENT := DEBUT;
            end loop;
            wait until BUSY = '0';
            assert now-FIN_HAUT >= 300 us report "Pause reset trop courte" severity failure;
            TRAMES_OK <= N+1;
        end loop;
        wait;
    end process;
    watchdog : process
    begin
        wait for 3 ms;
        assert FIN report "Timeout TB_NEOPIXEL" severity failure;
        wait;
    end process;
end Test;
