library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity NEOPIXEL is
    generic (
        NB_LED       : positive := 12;
        F_CLK_KHZ    : positive := 50000;
        T_BIT_NS     : positive := 1240;
        T0H_NS       : positive := 360;
        T1H_NS       : positive := 760;
        T_RESET_US   : positive := 300
    );
    port (
        CLK       : in  std_logic;
        RESET_N   : in  std_logic;
        COULEURS  : in  std_logic_vector(24*NB_LED-1 downto 0);
        START     : in  std_logic;
        DATA_OUT  : out std_logic;
        BUSY      : out std_logic
    );
end NEOPIXEL;

architecture Behavioral of NEOPIXEL is
    -- Arrondi au cycle le plus proche. Produit limite pour les frequences usuelles.
    constant NB_BITS   : positive := 24*NB_LED;
    constant C_BIT     : positive := (F_CLK_KHZ*T_BIT_NS+500000)/1000000;
    constant C_0H      : positive := (F_CLK_KHZ*T0H_NS+500000)/1000000;
    constant C_1H      : positive := (F_CLK_KHZ*T1H_NS+500000)/1000000;
    -- Arrondi vers le haut : la pause minimale est toujours respectee.
    constant C_RESET   : positive := (F_CLK_KHZ*T_RESET_US+999)/1000;
    type ETAT_TYPE is (PAUSE_RESET, ATTENTE, ENVOI);
    signal ETAT        : ETAT_TYPE;
    signal TRAME       : std_logic_vector(NB_BITS-1 downto 0);
    signal INDEX_BIT   : natural range 0 to NB_BITS-1;
    signal CPT_BIT     : natural range 0 to C_BIT-1;
    signal CPT_RESET   : natural range 0 to C_RESET-1;
    signal DOUT_REG    : std_logic;
    signal DUREE_H     : positive range 1 to C_BIT;
begin
    assert C_0H < C_1H and C_1H < C_BIT
        report "Temporisations NeoPixel invalides" severity failure;

    DATA_OUT <= DOUT_REG;
    BUSY <= '0' when ETAT = ATTENTE else '1';
    DUREE_H <= C_1H when TRAME(INDEX_BIT) = '1' else C_0H;

    process(CLK, RESET_N)
    begin
        if RESET_N = '0' then
            ETAT      <= PAUSE_RESET;
            TRAME     <= (others => '0');
            INDEX_BIT <= NB_BITS-1;
            CPT_BIT   <= 0;
            CPT_RESET <= 0;
            DOUT_REG  <= '0';
        elsif rising_edge(CLK) then
            case ETAT is
                when PAUSE_RESET =>
                    DOUT_REG <= '0';
                    if CPT_RESET = C_RESET-1 then
                        CPT_RESET <= 0;
                        ETAT <= ATTENTE;
                    else
                        CPT_RESET <= CPT_RESET+1;
                    end if;
                when ATTENTE =>
                    DOUT_REG <= '0';
                    if START = '1' then
                        -- Capture de toute la trame : aucune modification en cours d'envoi.
                        -- LED 0 dans les 24 bits de poids fort, ordre G,R,B.
                        TRAME <= COULEURS;
                        INDEX_BIT <= NB_BITS-1;
                        CPT_BIT <= 0;
                        DOUT_REG <= '1';
                        ETAT <= ENVOI;
                    end if;
                when ENVOI =>
                    if CPT_BIT = C_BIT-1 then
                        CPT_BIT <= 0;
                        if INDEX_BIT = 0 then
                            DOUT_REG <= '0';
                            CPT_RESET <= 0;
                            ETAT <= PAUSE_RESET;
                        else
                            INDEX_BIT <= INDEX_BIT-1;
                            DOUT_REG <= '1';
                        end if;
                    else
                        CPT_BIT <= CPT_BIT+1;
                        if CPT_BIT = DUREE_H-1 then
                            DOUT_REG <= '0';
                        end if;
                    end if;
            end case;
        end if;
    end process;
end Behavioral;
