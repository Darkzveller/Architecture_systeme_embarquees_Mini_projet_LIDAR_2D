-- Top Level de test sur DE10-Lite (partie 2.2.3)
-- Commande du servomoteur par les switchs et affichage de la consigne.
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity top_level_test_servo_1_2_3_seg is
    generic(
        F_CLK_KHZ        : positive := 50_000;
        PERIODE_PWM_MS   : positive := 20;
        IMPULSION_MIN_US : positive := 1000;
        IMPULSION_MAX_US : positive := 2000
    );
    port(
        MAX10_CLK1_50 : in  STD_LOGIC;
        KEY           : in  STD_LOGIC_VECTOR(0 downto 0);
        SW            : in  STD_LOGIC_VECTOR(9 downto 0);
        GPIO          : out STD_LOGIC_VECTOR(0 downto 0);
        LEDR     : out STD_LOGIC_VECTOR(9 downto 0);
        HEX0     : out STD_LOGIC_VECTOR(7 downto 0);
        HEX1     : out STD_LOGIC_VECTOR(7 downto 0);
        HEX2     : out STD_LOGIC_VECTOR(7 downto 0)
    );
end top_level_test_servo_1_2_3_seg;

architecture Behavioral of top_level_test_servo_1_2_3_seg is

    signal POSITION_META : STD_LOGIC_VECTOR(9 downto 0);
    signal POSITION_SYNC : STD_LOGIC_VECTOR(9 downto 0);
    signal ANGLE_DEC : natural range 0 to 180;

    signal UNITES    : STD_LOGIC_VECTOR(3 downto 0);
    signal DIZAINES  : STD_LOGIC_VECTOR(3 downto 0);
    signal CENTAINES : STD_LOGIC_VECTOR(3 downto 0);

    signal SEG_UNITES    : STD_LOGIC_VECTOR(0 to 6);
    signal SEG_DIZAINES  : STD_LOGIC_VECTOR(0 to 6);
    signal SEG_CENTAINES : STD_LOGIC_VECTOR(0 to 6);

begin

    -- Synchronisation des switchs pour l'affichage.
    -- L'IP servomoteur synchronise deja sa propre entree.
    process(MAX10_CLK1_50, KEY)
    begin
        if KEY(0) = '0' then
            POSITION_META <= (others => '0');
            POSITION_SYNC <= (others => '0');
        elsif rising_edge(MAX10_CLK1_50) then
            POSITION_META <= SW;
            POSITION_SYNC <= POSITION_META;
        end if;
    end process;

    -- Meme limitation que dans l'IP servomoteur.
    ANGLE_DEC <= 180 when unsigned(POSITION_SYNC) > to_unsigned(180, 10)
                 else to_integer(unsigned(POSITION_SYNC));

    U_SERVO : entity work.SERVOMOTEUR(Behavioral)
        generic map(
            F_CLK_KHZ        => F_CLK_KHZ,
            PERIODE_PWM_MS   => PERIODE_PWM_MS,
            IMPULSION_MIN_US => IMPULSION_MIN_US,
            IMPULSION_MAX_US => IMPULSION_MAX_US
        )
        port map(
            CLK      => MAX10_CLK1_50,
            RESET_N  => KEY(0),
            POSITION => SW,
            COMMANDE => GPIO(0)
        );

    -- Affichage binaire et decimal de la consigne, pas de l'angle mesure.
    LEDR <= STD_LOGIC_VECTOR(to_unsigned(ANGLE_DEC, 10));

    UNITES    <= STD_LOGIC_VECTOR(to_unsigned(ANGLE_DEC mod 10, 4));
    DIZAINES  <= STD_LOGIC_VECTOR(to_unsigned((ANGLE_DEC / 10) mod 10, 4));
    CENTAINES <= STD_LOGIC_VECTOR(to_unsigned((ANGLE_DEC / 100) mod 10, 4));

    U_HEX0 : entity work.SEVEN_SEG(COMB)
        port map(Data => UNITES, Pol => '0', Segout => SEG_UNITES);

    U_HEX1 : entity work.SEVEN_SEG(COMB)
        port map(Data => DIZAINES, Pol => '0', Segout => SEG_DIZAINES);

    U_HEX2 : entity work.SEVEN_SEG(COMB)
        port map(Data => CENTAINES, Pol => '0', Segout => SEG_CENTAINES);

    -- Points decimaux eteints.
    -- SEVEN_SEG utilise 0 to 6 (A a G), la carte 7 downto 0.
    -- Association par indice pour ne pas inverser les segments.
    G_SEG : for i in 0 to 6 generate
        HEX0(i) <= SEG_UNITES(i);
        HEX1(i) <= SEG_DIZAINES(i);
        HEX2(i) <= SEG_CENTAINES(i);
    end generate G_SEG;

    HEX0(7) <= '1';
    HEX1(7) <= '1';
    HEX2(7) <= '1';

end Behavioral;
