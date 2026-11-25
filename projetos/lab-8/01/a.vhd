library ieee;
use ieee.std_logic_1164.all;

entity state_machine is
    port (
        rst : in  std_logic;
        clk : in  std_logic;
        w   : in  std_logic;
        z   : out std_logic
    );
end entity state_machine;

architecture rtl of state_machine is
    type states is (A, B, C, D);
    signal state_now, next_state : states;
begin
    reg_state : process (clk, rst)
    begin
        if rst = '1' then
            state_now <= A;
        elsif rising_edge(clk) then
            state_now <= next_state;
        end if;
    end process;

    comb : process (state_now, w)
    begin
        case state_now is
            when A =>
                if w = '0' then
                    next_state <= C; z <= '1';
                else
                    next_state <= B; z <= '1';
                end if;
            when B =>
                if w = '0' then
                    next_state <= D; z <= '1';
                else
                    next_state <= C; z <= '0';
                end if;
            when C =>
                if w = '0' then
                    next_state <= B; z <= '0';
                else
                    next_state <= C; z <= '0';
                end if;
            when D =>
                if w = '0' then
                    next_state <= A; z <= '0';
                else
                    next_state <= C; z <= '1';
                end if;
        end case;
    end process;

end architecture rtl;
