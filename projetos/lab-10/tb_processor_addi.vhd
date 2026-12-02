--------------------------------------------------------------------------------
-- tb_processor_addi.vhd -- Laboratorio 10, Trabalhos 8/9
--
-- Testbench de integracao: roda o fibonacci2.mif REAL (usa ADDI para
-- inicializar r1..r4, em vez de IN) contra o processor_addi.vhd, conferindo
-- a sequencia de Fibonacci que sai via "out r20" no final do programa.
--
-- fibonacci2.m1ps usa: addi r4,r0,64 (base=64); addi r2,r4,-64 (r2=0);
-- addi r3,r4,-63 (r3=1); addi r1,r4,-56 (r1=n=8) -- confirma tambem a
-- extensao de sinal com imediato NEGATIVO (todos os addi usados aqui tem
-- imediato negativo, exceto o primeiro).
--
-- Renomeie fibonacci2.mif (da pasta Packages do pacote original, ou gere
-- de novo com o montador a partir de fibonacci2.m1ps) para "fibonacci.mif"
-- antes de simular -- e' o nome fixo esperado pelo generic MIF_FILE.
--
-- Sequencia de Fibonacci esperada (fib(0)..fib(8)): 0,1,1,2,3,5,8,13,21.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.Processor.all; -- tudo em 'work' (sem biblioteca 'Packages' separada, ver processor.vhd)

entity tb_processor_addi is
end entity tb_processor_addi;

architecture sim of tb_processor_addi is
  signal clock  : std_logic := '0';
  signal reset  : std_logic := '0';
  signal io_in  : std_logic_vector(31 downto 0) := (others => '0');
  signal dbus, rsource1, rsource2, io_out, im_address, im_instr, instr : std_logic_vector(31 downto 0);
  signal stat_cvnz : std_logic_vector(3 downto 0);
  signal pc_ld, ir_ld, pc_inc, alu2dbus, dm_rd, dm_wr, pcldEn,
         reg2io, io2reg, reg_wr, stat_wr, dm2dbus : std_logic;

  type saidas_t is array (0 to 8) of integer;
  constant FIB_ESPERADO : saidas_t := (0, 1, 1, 2, 3, 5, 8, 13, 21); -- fib(0)..fib(8)

begin

  UUT : entity work.processor_addi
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

  saida_proc : process
    variable idx : natural := 0;
  begin
    reset <= '1';
    wait for 25 ns;
    reset <= '0';

    while idx <= 8 loop
      wait until rising_edge(clock) and reg2io = '1';
      wait for 1 ns;
      assert to_integer(unsigned(io_out)) = FIB_ESPERADO(idx)
        report "Falha na saida " & integer'image(idx) & ": esperado fib=" &
               integer'image(FIB_ESPERADO(idx)) & ", recebido=" &
               integer'image(to_integer(unsigned(io_out)))
        severity error;
      idx := idx + 1;
    end loop;

    report "Verificacao concluida (processor_addi + fibonacci2.mif real, ADDI com imediatos negativos): sequencia de Fibonacci (0,1,1,2,3,5,8,13,21) conferida via 'out' -- OK.";
    wait;
  end process saida_proc;

end architecture sim;
