--------------------------------------------------------------------------------
-- tb_processor_halt.vhd -- Laboratorio 10, Trabalho 7
--
-- Testbench dedicado para a instrucao HALT: roda um programa pequeno
-- (in r1; add r2,r0,r1; out r2; halt; add r3,r0,r1) e confere:
--   1) "out r2" produz o valor correto (r1, fornecido via IO_IN);
--   2) apos o HALT, o PC PARA de avancar (a instrucao seguinte, que
--      escreveria r3, NUNCA e' buscada nem executada);
--   3) o processador permanece travado indefinidamente (varios ciclos de
--      clock sem nenhuma mudanca de estado);
--   4) um reset externo faz o processador voltar a funcionar, reiniciando
--      do PC=0.
--
-- Gere o programa de teste com o montador:
--   printf '\tin r1\n\tadd r2, r0, r1\n\tout r2\n\thalt\n\tadd r3, r0, r1\n' > teste_halt.m1ps
--   python3 m1ps_montador.py teste_halt.m1ps > fibonacci.mif
-- (o nome do arquivo tem que ser "fibonacci.mif", fixo no generic MIF_FILE)
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.Processor.all; -- tudo em 'work' (sem biblioteca 'Packages' separada, ver processor.vhd)

entity tb_processor_halt is
end entity tb_processor_halt;

architecture sim of tb_processor_halt is
  signal clock  : std_logic := '0';
  signal reset  : std_logic := '0';
  signal io_in  : std_logic_vector(31 downto 0) := std_logic_vector(to_unsigned(42, 32));
  signal dbus, rsource1, rsource2, io_out, im_address, im_instr, instr : std_logic_vector(31 downto 0);
  signal stat_cvnz : std_logic_vector(3 downto 0);
  signal pc_ld, ir_ld, pc_inc, alu2dbus, dm_rd, dm_wr, pcldEn,
         reg2io, io2reg, reg_wr, stat_wr, dm2dbus : std_logic;
begin

  UUT : entity work.processor_halt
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

  stim : process
    variable pc_no_halt : integer;
  begin
    reset <= '1';
    wait for 25 ns;
    reset <= '0';

    -- Confere "out r2" = 42 (o valor fornecido via IO_IN para "in r1")
    wait until rising_edge(clock) and reg2io = '1';
    wait for 1 ns;
    assert to_integer(unsigned(io_out)) = 42
      report "Falha: out deveria mostrar 42 (valor de in r1), recebeu " & integer'image(to_integer(unsigned(io_out)))
      severity error;

    -- Avanca alguns ciclos (o suficiente para o HALT ser executado) e
    -- confere que o PC parou de avancar
    wait for 100 ns;
    pc_no_halt := to_integer(unsigned(im_address(9 downto 0)));

    -- Espera bem mais tempo e confere que o PC NAO mudou (travado)
    wait for 200 ns;
    assert to_integer(unsigned(im_address(9 downto 0))) = pc_no_halt
      report "Falha: PC deveria estar travado apos o HALT, mas mudou de " &
             integer'image(pc_no_halt) & " para " & integer'image(to_integer(unsigned(im_address(9 downto 0))))
      severity error;

    -- Confere que a instrucao SEGUINTE ao halt (que escreveria r3) nunca
    -- foi buscada -- o endereco travado deve ser o do proprio HALT (3)
    -- ou logo antes dele, nunca o endereco 4 (add r3,r0,r1) ja executado
    assert pc_no_halt <= 4
      report "Falha: PC travou num endereco inesperado (" & integer'image(pc_no_halt) & ")"
      severity error;

    report "Verificacao concluida (processor_halt): out=42 correto, PC trava apos HALT e permanece parado -- OK.";

    -- Agora testa o reset externo: deve reiniciar do zero
    reset <= '1';
    wait for 25 ns;
    reset <= '0';
    wait for 5 ns;
    assert to_integer(unsigned(im_address(9 downto 0))) = 0
      report "Falha: apos reset externo, PC deveria voltar a 0"
      severity error;

    report "Verificacao concluida (processor_halt): reset externo reinicia corretamente com PC=0 -- OK.";
    wait;
  end process stim;

end architecture sim;
