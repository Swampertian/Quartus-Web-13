--------------------------------------------------------------------------------
-- tb_ball_demo_visual.vhd -- NAO E' um testbench de verificacao (sem
-- asserts) -- so gera uma trajetoria longa (varios quiques, varias cores)
-- para servir de exemplo visual com vcd_to_frames.py.
--------------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_ball_demo_visual is
end entity tb_ball_demo_visual;

architecture sim of tb_ball_demo_visual is
  constant W : natural := 128;
  constant H : natural := 96;
  signal clk27M         : std_logic := '0';
  signal tick_movimento  : std_logic := '0';
  signal limpar          : std_logic := '0';
  signal write_enable    : std_logic;
  signal write_addr      : integer range 0 to W*H - 1;
  signal write_addr_slv  : std_logic_vector(13 downto 0); -- copia de write_addr em
                                                            -- std_logic_vector, so
                                                            -- para o dump de VCD --
                                                            -- ModelSim nao despeja
                                                            -- sinais 'integer' puros
                                                            -- via "vcd add -r"
  signal data_in         : std_logic_vector(2 downto 0);
  signal limpando        : std_logic;
begin

  UUT : entity work.ball_logic
    generic map (NUM_HORZ_PIXELS => W, NUM_VERT_PIXELS => H)
    port map (
      clk27M => clk27M, tick_movimento => tick_movimento, limpar => limpar,
      write_enable => write_enable, write_addr => write_addr, data_in => data_in,
      limpando => limpando
    );

  write_addr_slv <= std_logic_vector(to_unsigned(write_addr, 14));

  clk_proc : process
  begin
    clk27M <= '0'; wait for 5 ns;
    clk27M <= '1'; wait for 5 ns;
  end process clk_proc;

  stim_proc : process
  begin
    for i in 1 to 800 loop
      tick_movimento <= '1';
      wait until rising_edge(clk27M); wait for 1 ns;
      tick_movimento <= '0';
    end loop;
    wait;
  end process stim_proc;

end architecture sim;
