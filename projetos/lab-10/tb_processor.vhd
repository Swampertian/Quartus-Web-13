--------------------------------------------------------------------------------
-- tb_processor.vhd -- Laboratorio 10, Trabalho 3
--
-- Testbench de integracao completa: roda o fibonacci.mif REAL (nao um teste
-- artificial) contra o processor.vhd reconstruido, orquestrando as 4
-- entradas ("in r1..r4") no momento certo (detectando cada leitura via
-- IO_2_Reg='1' na borda de subida) e conferindo a sequencia de Fibonacci
-- que sai via "out r20" no final do programa.
--
-- Entradas fornecidas: n=4 (r1), 0 (r2), 1 (r3), 100 (r4, endereco base em
-- DM). Sequencia de Fibonacci esperada (fib(0)..fib(4)): 0,1,1,2,3.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.Processor.all; -- tudo em 'work' (sem biblioteca 'Packages' separada, ver processor.vhd)

entity tb_processor is
end entity tb_processor;

architecture sim of tb_processor is
  signal clock  : std_logic := '0';
  signal reset  : std_logic := '0';
  signal io_in  : std_logic_vector(31 downto 0) := (others => '0');
  signal dbus, rsource1, rsource2, io_out, im_address, im_instr, instr : std_logic_vector(31 downto 0);
  signal stat_cvnz : std_logic_vector(3 downto 0);
  signal pc_ld, ir_ld, pc_inc, alu2dbus, dm_rd, dm_wr, pcldEn,
         reg2io, io2reg, reg_wr, stat_wr, dm2dbus : std_logic;

  type fila_t is array (0 to 3) of std_logic_vector(31 downto 0);
  constant ENTRADAS : fila_t := (
    0 => std_logic_vector(to_unsigned(4, 32)),   -- r1 = n = 4
    1 => std_logic_vector(to_unsigned(0, 32)),   -- r2 = 0
    2 => std_logic_vector(to_unsigned(1, 32)),   -- r3 = 1
    3 => std_logic_vector(to_unsigned(100, 32))  -- r4 = endereco base em DM
  );

  type saidas_t is array (0 to 4) of integer;
  constant FIB_ESPERADO : saidas_t := (0, 1, 1, 2, 3); -- fib(0)..fib(4)

begin

  UUT : entity work.m1ps_processor
    port map (
      clock => clock, reset => reset, IO_IN => io_in,
      DBus => dbus, RSource1 => rsource1, RSource2 => rsource2, IO_OUT => io_out,
      IM_address => im_address, IM_instruction_out => im_instr, instruction => instr,
      stat_CVNZ => stat_cvnz,
      Pc_Ld => pc_ld, IR_Ld => ir_ld, Pc_Inc => pc_inc, ALU_2_DBus => alu2dbus,
      DM_Rd => dm_rd, DM_Wr => dm_wr, PC_Ld_En => pcldEn,
      Reg_2_IO => reg2io, IO_2_Reg => io2reg, Reg_Wr => reg_wr, Stat_Wr => stat_wr,
      DM_2_DBus => dm2dbus
    );

  clk_proc : process
  begin
    clock <= '0'; wait for 5 ns;
    clock <= '1'; wait for 5 ns;
  end process clk_proc;

  -- Fornece as 4 entradas na ordem certa, detectando cada leitura "in" via
  -- IO_2_Reg='1' numa borda de subida (avanca para o proximo valor da fila
  -- logo apos cada leitura detectada, preparando-o antes da PROXIMA leitura)
  entrada_proc : process
    variable idx : natural := 0;
  begin
    io_in <= ENTRADAS(0);
    wait until reset = '0';
    while idx < 3 loop
      wait until rising_edge(clock) and io2reg = '1';
      wait for 1 ns;
      idx := idx + 1;
      io_in <= ENTRADAS(idx);
    end loop;
    wait;
  end process entrada_proc;

  -- Captura cada valor enviado via "out" (Reg_2_IO='1' numa borda de
  -- subida -- o valor esta em RSource1/io_out nesse instante) e confere
  -- contra a sequencia de Fibonacci esperada.
  saida_proc : process
    variable idx : natural := 0;
  begin
    reset <= '1';
    wait for 25 ns;
    reset <= '0';

    while idx <= 4 loop
      wait until rising_edge(clock) and reg2io = '1';
      wait for 1 ns;
      assert to_integer(unsigned(io_out)) = FIB_ESPERADO(idx)
        report "Falha na saida " & integer'image(idx) & ": esperado fib=" &
               integer'image(FIB_ESPERADO(idx)) & ", recebido=" &
               integer'image(to_integer(unsigned(io_out)))
        severity error;
      idx := idx + 1;
    end loop;

    report "Verificacao concluida (processor + fibonacci.mif real): sequencia de Fibonacci (0,1,1,2,3) conferida via 'out' -- OK.";
    wait;
  end process saida_proc;

end architecture sim;
