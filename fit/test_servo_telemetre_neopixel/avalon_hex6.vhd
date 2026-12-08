library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity avalon_hex6 is
  port (
    clk   : in std_logic;
    reset : in std_logic;
    -- Avalon-MM slave (minimal)
    avs_address     : in std_logic_vector(2 downto 0); -- 0..5 (word address)
    avs_read        : in std_logic;
    avs_write       : in std_logic;
    avs_writedata   : in std_logic_vector(31 downto 0);
    avs_readdata    : out std_logic_vector(31 downto 0);
    avs_waitrequest : out std_logic;
    -- Vers afficheurs 7 segments
    HEX0 : out std_logic_vector(6 downto 0);
    HEX1 : out std_logic_vector(6 downto 0);
    HEX2 : out std_logic_vector(6 downto 0);
    HEX3 : out std_logic_vector(6 downto 0);
    HEX4 : out std_logic_vector(6 downto 0);
    HEX5 : out std_logic_vector(6 downto 0)
  );
end entity;
architecture rtl of avalon_hex6 is
  -- 6 registres internes, chacun stocke un nibble (0..15)
  type t_regs is array (0 to 5) of std_logic_vector(3 downto 0);
  signal regs : t_regs := (others => (others => '0'));
  -- Encodeur HEX -> 7 segments, actif à 0, ordre g f e d c b a
  function hex_to_7seg_active_low(n : std_logic_vector(3 downto 0)) return
    std_logic_vector is
    variable s : std_logic_vector(6 downto 0);
  begin
    case n is
      when "0000" => s := "1000000"; -- 0
      when "0001" => s := "1111001"; -- 1
      when "0010" => s := "0100100"; -- 2
      when "0011" => s := "0110000"; -- 3
      when "0100" => s := "0011001"; -- 4
      when "0101" => s := "0010010"; -- 5
      when "0110" => s := "0000010"; -- 6
      when "0111" => s := "1111000"; -- 7
      when "1000" => s := "0000000"; -- 8
      when "1001" => s := "0010000"; -- 9
      when "1010" => s := "0001000"; -- A
      when "1011" => s := "0000011"; -- b
      when "1100" => s := "1000110"; -- C
      when "1101" => s := "0100001"; -- d
      when "1110" => s := "0000110"; -- E
      when others => s := "0001110"; -- F
    end case;
    return s;
  end function;
  signal readdata_r : std_logic_vector(31 downto 0) := (others => '0');
begin
  -- Périphérique toujours prêt
  avs_waitrequest <= '0';
  avs_readdata    <= readdata_r;
  -- Accès registres : write/read synchrones (simple et robuste pour Avalon)
  process (clk)
    variable a : integer;
  begin
    if rising_edge(clk) then
      if reset = '1' then
        regs       <= (others => (others => '0'));
        readdata_r <= (others => '0');
      else
        a := to_integer(unsigned(avs_address));
        -- WRITE
        if avs_write = '1' then
          if (a >= 0) and (a <= 5) then
            regs(a)            <= avs_writedata(3 downto 0);
          end if;
        end if;
        -- READ
        if avs_read = '1' then
          readdata_r             <= (others => '0');
          if (a >= 0) and (a     <= 5) then
            readdata_r(3 downto 0) <= regs(a);
          end if;
        end if;
      end if;
    end if;
  end process;
  -- Sorties combinatoires (encodage interne)
  HEX0 <= hex_to_7seg_active_low(regs(0));
  HEX1 <= hex_to_7seg_active_low(regs(1));
  HEX2 <= hex_to_7seg_active_low(regs(2));
  HEX3 <= hex_to_7seg_active_low(regs(3));
  HEX4 <= hex_to_7seg_active_low(regs(4));
  HEX5 <= hex_to_7seg_active_low(regs(5));
end architecture;