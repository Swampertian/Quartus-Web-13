library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_ball_logic is
end entity tb_ball_logic;

architecture sim of tb_ball_logic is
  constant W : natural := 128;
  constant H : natural := 96;

  signal clk27M         : std_logic := '0';
  signal tick_movimento : std_logic := '0';
  signal limpar         : std_logic := '0';
  signal write_enable   : std_logic;
  signal write_addr     : integer range 0 to W*H - 1;
  signal write_addr_slv : std_logic_vector(13 downto 0);
  signal data_in        : std_logic_vector(2 downto 0);
  signal limpando       : std_logic;
  signal fim            : boolean := false;

  function proxima_cor(c : std_logic_vector(2 downto 0)) return std_logic_vector is
  begin
    if c = "111" then
      return "001";
    else
      return std_logic_vector(unsigned(c) + 1);
    end if;
  end function;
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
    while not fim loop
      clk27M <= '0'; wait for 5 ns;
      clk27M <= '1'; wait for 5 ns;
    end loop;
    wait;
  end process clk_proc;

  stim_proc : process
    procedure ticks(n : natural) is
    begin
      for i in 1 to n loop
        tick_movimento <= '1';
        wait until rising_edge(clk27M); wait for 1 ns;
        tick_movimento <= '0';
        wait until rising_edge(clk27M); wait for 1 ns;
      end loop;
    end procedure;
  begin
    wait until rising_edge(clk27M); wait for 1 ns;
    assert limpando = '0' report "deveria comecar em movimento" severity error;
    ticks(300);

    limpar <= '1';
    wait until rising_edge(clk27M); wait for 1 ns;
    limpar <= '0';
    assert limpando = '1' report "limpar nao iniciou a limpeza" severity error;
    ticks(20);
    wait until limpando = '0';
    wait until rising_edge(clk27M); wait for 1 ns;

    ticks(300);

    limpar <= '1';
    wait until rising_edge(clk27M); wait for 1 ns;
    limpar <= '0';
    wait until limpando = '0';
    wait until rising_edge(clk27M); wait for 1 ns;
    ticks(50);

    wait for 50 ns;
    fim <= true;
    wait;
  end process stim_proc;

  check_proc : process
    variable prox_limp : natural := 0;
    variable varreduras : natural := 0;
    variable coloridas : natural := 0;
    variable quiques   : natural := 0;
    variable erros     : natural := 0;
    variable tem_ant   : boolean := false;
    variable x, y, x_ant, y_ant : integer := 0;
    variable cor_ant   : std_logic_vector(2 downto 0);
    variable borda     : boolean;
  begin
    wait until rising_edge(clk27M) or fim;
    if fim then
      assert varreduras = 2
        report "esperadas 2 varreduras de limpeza, houve " & integer'image(varreduras)
        severity error;
      assert quiques >= 8
        report "poucos quiques: " & integer'image(quiques) severity error;
      if varreduras /= 2 or quiques < 8 then erros := erros + 1; end if;
      report "FIM: " & integer'image(varreduras) & " limpezas, "
           & integer'image(coloridas) & " pixels de rastro, "
           & integer'image(quiques) & " quiques (trocas de cor), "
           & integer'image(erros) & " erro(s)" severity note;
      wait;
    end if;

    if write_enable = '1' then
      if data_in = "000" then
        if write_addr /= prox_limp then
          erros := erros + 1;
          report "limpeza fora de ordem: endereco " & integer'image(write_addr)
               & ", esperado " & integer'image(prox_limp) severity error;
        end if;
        if prox_limp = W*H - 1 then
          prox_limp  := 0;
          varreduras := varreduras + 1;
          tem_ant    := false;
        else
          prox_limp := prox_limp + 1;
        end if;
      else
        coloridas := coloridas + 1;
        x := write_addr mod W;
        y := write_addr / W;
        if prox_limp /= 0 then
          erros := erros + 1;
          report "escrita colorida no meio da limpeza" severity error;
        end if;
        if not tem_ant then
          if x /= W/2 or y /= H/2 or data_in /= "001" then
            erros := erros + 1;
            report "bola nao recomecou em (W/2,H/2) com a cor 001" severity error;
          end if;
        else
          if abs (x - x_ant) /= 1 or abs (y - y_ant) /= 1 then
            erros := erros + 1;
            report "movimento invalido de (" & integer'image(x_ant) & ","
                 & integer'image(y_ant) & ") para (" & integer'image(x) & ","
                 & integer'image(y) & ")" severity error;
          end if;
          borda := x_ant = 0 or x_ant = W-1 or y_ant = 0 or y_ant = H-1;
          if borda then
            quiques := quiques + 1;
            if data_in /= proxima_cor(cor_ant) then
              erros := erros + 1;
              report "cor nao avancou apos quique" severity error;
            end if;
          elsif data_in /= cor_ant then
            erros := erros + 1;
            report "cor mudou sem quique" severity error;
          end if;
        end if;
        tem_ant := true;
        x_ant   := x;
        y_ant   := y;
        cor_ant := data_in;
      end if;
    end if;
  end process check_proc;

end architecture sim;
