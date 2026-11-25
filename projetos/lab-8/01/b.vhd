library ieee;
use ieee.std_logic_1164.all;

entity tb_state_machine is
end entity tb_state_machine;

architecture sim of tb_state_machine is
    signal rst, clk, w, z : std_logic := '0';
    constant T : time := 10 ns;
begin
    uut: entity work.state_machine
        port map (
            rst => rst,
            clk => clk,
            w   => w,
            z   => z
        );

    clk_gen: process
    begin
        clk <= '0'; wait for T/2;
        clk <= '1'; wait for T/2;
    end process;

    stim: process
    begin
        rst <= '1'; w <= '0'; wait for 2*T;
        rst <= '0';

        w <= '1'; wait for T;
        w <= '0'; wait for T;
        w <= '0'; wait for T;
        w <= '0'; wait for T;
        w <= '1'; wait for T;
        w <= '0'; wait for T;
        w <= '1'; wait for T;
        w <= '0'; wait for T;
        w <= '0'; wait for T;
        w <= '1'; wait for T;

        rst <= '1'; wait for T;
        rst <= '0';
        w <= '1'; wait for T;
        wait;
    end process;
end architecture sim;
