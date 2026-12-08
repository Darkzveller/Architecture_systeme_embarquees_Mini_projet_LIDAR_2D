library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TB_EXTENSION_NEOPIXEL_AVALON is end TB_EXTENSION_NEOPIXEL_AVALON;
architecture Test of TB_EXTENSION_NEOPIXEL_AVALON is
    constant NB_BITS : positive := 288;
    -- Registre 0 = RGB 123456 -> GRB 341256 ; LED 11 = RGB ABCDEF.
    constant TRAME_A : std_logic_vector(NB_BITS-1 downto 0) :=
        x"341256" & x"000000000000000000000000000000000000000000000000000000000000" & x"CDABEF";
    constant TRAME_B : std_logic_vector(NB_BITS-1 downto 0) :=
        x"FF0000" & x"000000000000000000000000000000000000000000000000000000000000" & x"CDABEF";
    signal CLK : std_logic := '0';
    signal RESET_N, CHIPSELECT : std_logic := '0';
    signal WRITE_N, READ_N : std_logic := '1';
    signal ADDRESS : std_logic_vector(3 downto 0) := (others => '0');
    signal WRITEDATA : std_logic_vector(31 downto 0) := (others => '0');
    signal READDATA : std_logic_vector(31 downto 0);
    signal DATA_OUT : std_logic;
    signal FIN : boolean := false;
    signal TRAMES_OK : natural := 0;
begin
    CLK <= not CLK after 10 ns when not FIN else '0';
    UUT : entity work.EXTENSION_NEOPIXEL_AVALON(Behavioral)
        port map (CLK => CLK, RESET_N => RESET_N, CHIPSELECT => CHIPSELECT,
                  ADDRESS => ADDRESS, WRITE_N => WRITE_N, READ_N => READ_N,
                  WRITEDATA => WRITEDATA, READDATA => READDATA, DATA_OUT => DATA_OUT);
    stimulus : process
        procedure ecrire(A : natural; D : std_logic_vector(31 downto 0); CS : std_logic := '1'; W : std_logic := '0') is
        begin
            wait until falling_edge(CLK);
            ADDRESS <= std_logic_vector(to_unsigned(A,4)); WRITEDATA <= D;
            CHIPSELECT <= CS; WRITE_N <= W;
            wait until falling_edge(CLK); CHIPSELECT <= '0'; WRITE_N <= '1';
        end procedure;
        procedure lire(A : natural; D : std_logic_vector(31 downto 0)) is
        begin
            wait until falling_edge(CLK);
            ADDRESS <= std_logic_vector(to_unsigned(A,4)); CHIPSELECT <= '1'; READ_N <= '0';
            wait for 1 ns;
            assert READDATA = D report "Lecture Avalon incorrecte, adresse " & integer'image(A) severity failure;
            wait until falling_edge(CLK); CHIPSELECT <= '0'; READ_N <= '1';
        end procedure;
        procedure attendre_libre is
        begin
            wait until falling_edge(CLK);
            ADDRESS <= x"F"; CHIPSELECT <= '1'; READ_N <= '0';
            wait for 1 ns;
            while READDATA(0) = '1' loop
                wait until falling_edge(CLK); wait for 1 ns;
            end loop;
            wait until falling_edge(CLK); CHIPSELECT <= '0'; READ_N <= '1';
        end procedure;
    begin
        wait for 100 ns; RESET_N <= '1';
        lire(15,x"00000001"); lire(0,x"00000000");
        attendre_libre;
        ecrire(0,x"00123456"); ecrire(11,x"00ABCDEF");
        ecrire(0,x"00FFFFFF",'0'); ecrire(0,x"00FFFFFF",'1','1');
        ecrire(12,x"00FFFFFF"); lire(12,x"00000000");
        lire(0,x"00123456"); lire(11,x"00ABCDEF");
        ecrire(15,x"00000000"); lire(15,x"00000000");
        ecrire(15,x"00000001"); lire(15,x"00000001");
        wait for 10 us;
        ecrire(0,x"0000FF00"); lire(0,x"0000FF00");
        ecrire(15,x"00000001"); -- Ignore pendant BUSY.
        attendre_libre;
        ecrire(15,x"00000001");
        attendre_libre;
        assert TRAMES_OK = 2 report "Nombre de trames Avalon incorrect" severity failure;
        RESET_N <= '0'; wait for 100 ns; RESET_N <= '1';
        lire(0,x"00000000"); lire(11,x"00000000"); lire(15,x"00000001");
        report "TB_EXTENSION_NEOPIXEL_AVALON : tous les tests OK" severity note;
        FIN <= true; wait;
    end process;
    moniteur : process
        variable DEBUT, PRECEDENT, FIN_HAUT : time;
        variable ATTENDU : std_logic_vector(NB_BITS-1 downto 0);
    begin
        for N in 0 to 1 loop
            if N = 0 then ATTENDU := TRAME_A; else ATTENDU := TRAME_B; end if;
            for I in NB_BITS-1 downto 0 loop
                wait until rising_edge(DATA_OUT); DEBUT := now;
                if I /= NB_BITS-1 then
                    assert DEBUT-PRECEDENT = 1240 ns report "Periode incorrecte" severity failure;
                elsif N /= 0 then
                    assert DEBUT-FIN_HAUT >= 300 us report "Pause trop courte" severity failure;
                end if;
                wait until falling_edge(DATA_OUT); FIN_HAUT := now;
                if ATTENDU(I) = '1' then
                    assert FIN_HAUT-DEBUT = 760 ns report "Bit Avalon 1 incorrect" severity failure;
                else
                    assert FIN_HAUT-DEBUT = 360 ns report "Bit Avalon 0 incorrect" severity failure;
                end if;
                PRECEDENT := DEBUT;
            end loop;
            TRAMES_OK <= N+1;
        end loop;
        wait;
    end process;
    watchdog : process
    begin
        wait for 3 ms;
        assert FIN report "Timeout TB_EXTENSION_NEOPIXEL_AVALON" severity failure;
        wait;
    end process;
end Test;
