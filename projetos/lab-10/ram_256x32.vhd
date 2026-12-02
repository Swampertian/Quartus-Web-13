library ieee;
use ieee.std_logic_1164.all;

entity ram_256x32 is
    port (
        clock, WrEn   : in  std_logic;
        address : in  std_logic_vector(9 downto 0);
        dataIn  : in  std_logic_vector(31 downto 0);
        dataOut : out std_logic_vector(31 downto 0)
    );
end entity ram_256x32;

architecture estrutural of ram_256x32 is
    signal wr_banco0, wr_banco1 : std_logic;
    signal q_banco0, q_banco1 : std_logic_vector(31 downto 0);
begin

    wr_banco0 <= WrEn when Address(9 downto 7) = "000" else '0';
    wr_banco1 <= WrEn when Address(9 downto 7) = "001" else '0';

    -- Cada repeticao cria um byte em cada banco: 4 x 2 = 8 RAMs.
    gen_bytes : for i in 0 to 3 generate
        banco0 : entity work.ram_generica
            generic map (DATA_WIDTH => 8, ADDR_WIDTH => 7)
            port map (
                Clock   => Clock,
                WrEn    => wr_banco0,
                Address => Address(6 downto 0),
                Data    => DataIn(8*i+7 downto 8*i),
                Q       => q_banco0(8*i+7 downto 8*i)
            );

        banco1 : entity work.ram_generica
            generic map (DATA_WIDTH => 8, ADDR_WIDTH => 7)
            port map (
                Clock   => Clock,
                WrEn    => wr_banco1,
                Address => Address(6 downto 0),
                Data    => DataIn(8*i+7 downto 8*i),
                Q       => q_banco1(8*i+7 downto 8*i)
            );
    end generate gen_bytes;

    with Address(9 downto 7) select
        DataOut <= q_banco0       when "000",
                   q_banco1       when "001",
                   (others => 'Z') when others;
end architecture estrutural;
