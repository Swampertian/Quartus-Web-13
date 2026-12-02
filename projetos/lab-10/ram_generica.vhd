library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Para facilitar na 2, já criei uma generica.
entity ram_generica is
    generic (
        DATA_WIDTH : positive := 8; -- 1 Byte = 8 bits
        ADDR_WIDTH : positive := 7
    );
    port (
        clock, WrEn   : in  std_logic;
        address : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
        data    : in  std_logic_vector(DATA_WIDTH-1 downto 0);
        q       : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end entity ram_generica;

architecture rtl of ram_generica is
    type ram_type is array (0 to 2**ADDR_WIDTH-1) of std_logic_vector(DATA_WIDTH-1 downto 0);
    signal ram : ram_type;
begin

    process (clock)
    begin
        if rising_edge(clock) then
            if WrEn = '1' then
                ram(to_integer(unsigned(address))) <= data;
            end if;
        end if;
    end process;

    Q <= ram(to_integer(unsigned(address)));
end architecture rtl;
