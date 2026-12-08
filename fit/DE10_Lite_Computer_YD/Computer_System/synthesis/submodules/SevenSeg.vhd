-- SevenSeg.vhd : encodeur sept segments fourni
-- Segout(0) = A, ..., Segout(6) = G
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity SEVEN_SEG is
    port ( Data   : in  std_logic_vector(3 downto 0);
           Pol    : in  std_logic;
           Segout : out std_logic_vector(0 to 6) );
end entity SEVEN_SEG;

architecture COMB of SEVEN_SEG is
    signal segments : std_logic_vector(0 to 6);
begin
    with Data select
        segments <= "1111110" when "0000", -- 0
                    "0110000" when "0001", -- 1
                    "1101101" when "0010", -- 2
                    "1111001" when "0011", -- 3
                    "0110011" when "0100", -- 4
                    "1011011" when "0101", -- 5
                    "1011111" when "0110", -- 6
                    "1110000" when "0111", -- 7
                    "1111111" when "1000", -- 8
                    "1111011" when "1001", -- 9
                    "1110111" when "1010", -- A
                    "0011111" when "1011", -- b
                    "1001110" when "1100", -- C
                    "0111101" when "1101", -- d
                    "1001111" when "1110", -- E
                    "1000111" when "1111", -- F
                    "0000000" when others;

    process(segments, Pol)
    begin
        if Pol = '1' then
            Segout <= segments;
        else
            Segout <= not segments;
        end if;
    end process;
end architecture COMB;
