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
                if w = '1' then next_state <= B; else next_state <= A; end if;
            when B =>
                if w = '0' then next_state <= C; else next_state <= B; end if;
            when C =>
                if w = '1' then next_state <= D; else next_state <= C; end if;
            when D =>
                if w = '1' then next_state <= A; else next_state <= D; end if;
        end case;
    end process;

    z <= '1' when state_now = B else '0';

end architecture rtl;
