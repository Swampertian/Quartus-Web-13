library IEEE;
use IEEE.std_logic_1164.all;

entity tb_ball_vgacon is
end entity tb_ball_vgacon;

architecture sim of tb_ball_vgacon is
  signal clk27M     : std_logic := '0';
  signal rstn_botao : std_logic := '1';
  signal red, green, blue : std_logic_vector(3 downto 0);
  signal hsync, vsync     : std_logic;
  signal fim        : boolean := false;
begin
  uut : entity work.ball_vgacon
    generic map (TICKS_POR_MOV => 2000)
    port map (
      clk27M => clk27M, rstn_botao => rstn_botao,
      red => red, green => green, blue => blue,
      hsync => hsync, vsync => vsync
    );

  clk_proc : process
  begin
    while not fim loop
      clk27M <= '0'; wait for 18.5 ns;
      clk27M <= '1'; wait for 18.5 ns;
    end loop;
    wait;
  end process clk_proc;

  stim_proc : process
    variable q1, q2, q3 : natural;

    procedure conta_quadro(variable n : out natural) is
      variable c : natural := 0;
    begin
      loop
        wait until rising_edge(clk27M);
        exit when vsync = '0';
        if red(0) = '1' or green(0) = '1' or blue(0) = '1' then
          c := c + 1;
        end if;
      end loop;
      wait until vsync = '1';
      n := c;
    end procedure;
  begin
    wait until vsync = '0';
    wait until vsync = '1';
    conta_quadro(q1);
    conta_quadro(q2);
    report "pixels acesos: quadro 1 = " & integer'image(q1)
         & ", quadro 2 = " & integer'image(q2) severity note;
    assert q2 > q1 report "rastro nao cresceu entre os quadros" severity error;

    for i in 1 to 3 loop
      conta_quadro(q2);
    end loop;
    report "pixels acesos antes de limpar = " & integer'image(q2) severity note;

    rstn_botao <= '0';
    wait for 2 us;
    rstn_botao <= '1';
    conta_quadro(q3);
    conta_quadro(q3);
    report "pixels acesos apos limpar = " & integer'image(q3) severity note;
    assert q3 < q2 report "a tela nao foi apagada pelo botao" severity error;

    report "FIM tb_ball_vgacon" severity note;
    fim <= true;
    wait;
  end process stim_proc;

end architecture sim;
