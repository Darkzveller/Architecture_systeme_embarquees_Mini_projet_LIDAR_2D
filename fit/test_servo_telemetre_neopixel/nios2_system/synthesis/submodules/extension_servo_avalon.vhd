-- Partie 2.3 : extension Avalon-MM en ecriture du servomoteur.
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity EXTENSION_SERVO_AVALON is
    generic (
        F_CLK_KHZ        : positive := 50_000;
        PERIODE_PWM_MS   : positive := 20;
        IMPULSION_MIN_US : positive := 1000;
        IMPULSION_MAX_US : positive := 2000
    );
    port (
        CLK        : in  STD_LOGIC;
        RESET_N    : in  STD_LOGIC;
        CHIPSELECT : in  STD_LOGIC;
        WRITE_N    : in  STD_LOGIC;
        WRITEDATA  : in  STD_LOGIC_VECTOR(31 downto 0);
        COMMANDE   : out STD_LOGIC
    );
end entity EXTENSION_SERVO_AVALON;

architecture Behavioral of EXTENSION_SERVO_AVALON is
    signal POSITION_REG : STD_LOGIC_VECTOR(9 downto 0);
begin
    -- Registre de consigne Avalon : ecriture au front montant de CLK.
    -- Toute la donnee 32 bits est comparee avant reduction a 10 bits.
    process(CLK, RESET_N)
    begin
        if RESET_N = '0' then
            POSITION_REG <= (others => '0');
        elsif rising_edge(CLK) then
            if CHIPSELECT = '1' and WRITE_N = '0' then
                if unsigned(WRITEDATA) > to_unsigned(180, WRITEDATA'length) then
                    POSITION_REG <= std_logic_vector(to_unsigned(180, POSITION_REG'length));
                else
                    POSITION_REG <= WRITEDATA(9 downto 0);
                end if;
            end if;
        end if;
    end process;

    -- Reutilisation sans modification de l'IP de la partie 2.2.
    U_SERVO : entity work.SERVOMOTEUR(Behavioral)
        generic map (
            F_CLK_KHZ        => F_CLK_KHZ,
            PERIODE_PWM_MS   => PERIODE_PWM_MS,
            IMPULSION_MIN_US => IMPULSION_MIN_US,
            IMPULSION_MAX_US => IMPULSION_MAX_US
        )
        port map (
            CLK      => CLK,
            RESET_N  => RESET_N,
            POSITION => POSITION_REG,
            COMMANDE => COMMANDE
        );
end architecture Behavioral;
