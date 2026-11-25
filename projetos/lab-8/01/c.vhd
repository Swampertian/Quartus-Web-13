library ieee;
use ieee.std_logic_1164.all;

entity lab8_01 is
    port (
        SW   : in  std_logic_vector(1 downto 0);
        KEY  : in  std_logic_vector(0 downto 0);
        LEDR : out std_logic_vector(0 downto 0)
    );
end entity lab8_01;

architecture rtl of lab8_01 is
    signal clk : std_logic;
begin
    clk <= not KEY(0);

    fsm: entity work.state_machine
        port map (
            rst => SW(0),
            clk => clk,
            w   => SW(1),
            z   => LEDR(0)
        );
end architecture rtl;
