--------------------------------------------------------------------------------
-- processor_halt.vhd -- Laboratorio 10, Trabalho 7 (m1ps + HALT)
--
-- Copia de processor.vhd usando UC_halt (instruction de 6 bits) no lugar
-- da UC original. Restante do datapath identico.
--
--
-- Top-level ESTRUTURAL do processador, substituindo processor.bdf (esquematico
-- do Quartus, incompativel com o fluxo CLI/GHDL deste curso). Reconstruido a
-- partir da netlist do .bdf original (extraida programaticamente, casando
-- coordenadas geometricas de fios/portas), validado contra:
--   1) Packages/pack.vhd -- interface exata dos componentes;
--   2) decodificacao cruzada de fibonacci.mif contra fibonacci.m1ps;
--   3) o codigo-fonte do montador (m1ps_montador.py) -- fonte da verdade
--      para os opcodes e formatos de instrucao.
--
-- NOTA SOBRE O NOME DA ENTIDADE: chama-se "m1ps_processor", nao apenas
-- "processor", porque VHDL e' case-insensitive -- pack.vhd declara um
-- "PACKAGE Processor" (linha 4), e "processor"/"Processor" sao o MESMO
-- identificador para o compilador. GHDL aceita isso com apenas um aviso
-- ("hides package"), mas o Quartus trata como ERRO ("primary unit
-- 'processor' already exists in library 'work'") -- por isso o nome
-- precisou mudar. O COMPONENT "processor" declarado dentro do pacote
-- Processor (usado por mM_toplevel.vhd) continua com esse nome original
-- -- so' a ENTIDADE REAL, a que ele se liga via binding explicito, e' que
-- e' "m1ps_processor".
--
-- Formato de instrucao tipo-R (confirmado nas 3 fontes acima):
--   instruction(31 downto 29) : opcode (decodificado pela UC)
--   instruction(28)           : bit extra (usado por HALT/ADDI/polaridade de desvio)
--   instruction(27 downto 26) : ALU_Op (add=00,sub=01,and=10,or=11) OU
--                                seletor de flag p/ desvio condicional (Z,N,C,V)
--   instruction(25 downto 21) : Rd  (destino)          -> bank.WR_ADDR
--   instruction(20 downto 16) : Rs1 (fonte 1)           -> bank.RD_ADDR1
--   instruction(15 downto 11) : Rs2 (fonte 2)           -> bank.RD_ADDR2
--   instruction(25 downto 0)  : endereco de desvio/salto (formato J)
--
-- Logica de desvio condicional (reconstruida da rede AND3/OR2/XOR/MUX do
-- .bdf original, validada contra brz/brnz/brnn/j do fibonacci.mif):
--   flag_selecionada = Status(to_integer(instruction(27 downto 26)))  -- Z,N,C,V
--   incondicional     = instruction(28) and instruction(27) and instruction(26)  -- "111" = j
--   desvio_tomado     = incondicional or (flag_selecionada xor instruction(28))
--   Pc_Ld             = PC_Ld_En and desvio_tomado
--
-- lw/sw usam Rbase (instruction[20:16] = Rs1) DIRETO como endereco de
-- memoria de dados -- ver comentario junto a DM_inst para o porque (o
-- truque "ALU_Op=OR com Rs2=0" so funciona para lw, nao para sw).
--
-- PC usa FALLING_EDGE(clock) (diferente do resto do processador, que usa
-- borda de subida) e increment=1 (memoria enderecada por palavra, nao por
-- byte) -- confirmado em Packages/PC.vhd e no parametro do .bdf original.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.Processor.all; -- Quartus poe tudo em 'work' por padrao (sem biblioteca 'Packages' separada)

entity processor_halt is
	port (
		clock				:	 in STD_LOGIC;
		reset				:	 in STD_LOGIC;
		IO_IN				:	 in STD_LOGIC_VECTOR (31 downto 0);
		DBus				:	 out STD_LOGIC_VECTOR(31 downto 0);
		RSource1			:	 out STD_LOGIC_VECTOR(31 downto 0);
		RSource2			:	 out STD_LOGIC_VECTOR(31 downto 0);
		IO_OUT				:	 out STD_LOGIC_VECTOR(31 downto 0);
		IM_address			:	 out STD_LOGIC_VECTOR(31 downto 0);
		IM_instruction_out	:	 out STD_LOGIC_VECTOR(31 downto 0);
		instruction			:	 out STD_LOGIC_VECTOR(31 downto 0);
		stat_CVNZ			:	 out STD_LOGIC_VECTOR(3 downto 0);
		Pc_Ld				:	 out STD_LOGIC;
		IR_Ld				:	 out STD_LOGIC;
		Pc_Inc				:	 out STD_LOGIC;
		ALU_2_DBus			:	 out STD_LOGIC;
		DM_Rd				:	 out STD_LOGIC;
		DM_Wr				:	 out STD_LOGIC;
		PC_Ld_En			:	 out STD_LOGIC;
		Reg_2_IO			:	 out STD_LOGIC;
		IO_2_Reg			:	 out STD_LOGIC;
		Reg_Wr				:	 out STD_LOGIC;
		Stat_Wr				:	 out STD_LOGIC;
		DM_2_DBus			:	 out STD_LOGIC
	);
end entity processor_halt;

architecture estrutural of processor_halt is

	-- Tamanho das memorias IM/DM: o pack.vhd/enunciado original definia
	-- BITS_OF_ADDR=10 (1024 palavras), mas isso NAO cabe na EP2C20 real --
	-- leitura assincrona (exigida pelo enunciado do Lab09) nao mapeia para
	-- os blocos M4K dedicados (que so' fazem leitura sincrona), entao o
	-- Quartus tenta construir a memoria inteira em registradores: 1024x32
	-- = 32768 bits so' de armazenamento, MAIS a arvore de mux de leitura,
	-- excede os 18752 elementos logicos totais da EP2C20 (erro real:
	-- "Cannot convert all sets of registers into RAM megafunctions").
	-- Reduzido para 128 palavras (7 bits) -- ainda cobre com folga os
	-- programas de teste (fibonacci/fibonacci2/fibonacci3, bases de
	-- endereco 64 e 100, nunca passando de ~108). Ajuste esta constante se
	-- precisar de mais espaco e sua sintese comportar.
	constant BITS_ENDERECO_MEM : natural := 7;

	-- Sinais internos do datapath
	signal pc_out            : std_logic_vector(31 downto 0);
	signal im_dataout         : std_logic_vector(31 downto 0); -- "preir": saida crua da IM, antes do IR
	signal ir_out             : std_logic_vector(31 downto 0); -- "instruction": IR ja latcheado
	signal status_out         : std_logic_vector(31 downto 0);
	signal status_in          : std_logic_vector(31 downto 0);

	signal rs1, rs2           : std_logic_vector(31 downto 0); -- saidas do banco
	signal alu_f              : std_logic_vector(31 downto 0);
	signal alu_z, alu_c, alu_v, alu_n : std_logic;

	signal dbus_int           : std_logic_vector(31 downto 0);
	signal dm_dataout          : std_logic_vector(31 downto 0);

	-- Sinais de controle vindos da UC
	signal c_ir_ld, c_pc_inc, c_alu2dbus, c_dm_rd, c_dm_wr, c_pcldEn,
	       c_reg2io, c_io2reg, c_reg_wr, c_stat_wr, c_dm2dbus : std_logic;

	-- Logica de desvio condicional
	signal flag_selecionada  : std_logic;
	signal incondicional      : std_logic;
	signal desvio_tomado      : std_logic;
	signal pc_ld_int          : std_logic;

	-- Sinal intermediario: VHDL-93 nao aceita expressao inline como actual
	-- de port map em certos contextos (mesma licao de labs anteriores) --
	-- "000000" & ir_out(25 downto 0) precisa estar num sinal a parte antes
	-- de alimentar PC.DATA_IN.
	signal jump_target        : std_logic_vector(31 downto 0);

	-- Registro de alinhamento do endereco da IM: PC.vhd usa FALLING_EDGE
	-- (borda de descida), mas UC/reg(IR) usam borda de SUBIDA -- ambos
	-- reagem aos MESMOS sinais PC_Inc/IR_Ld, calculados JUNTOS pela UC no
	-- estado FETCH. Como a proxima borda de DESCIDA ocorre so' meio ciclo
	-- depois (contra um ciclo INTEIRO ate' a proxima SUBIDA), o PC avanca
	-- ANTES do IR ter capturado a instrucao do endereco correto -- sem
	-- este registro, o processador pula a primeira instrucao e todo
	-- fetch subsequente usa o endereco "adiantado" em 1. Este registro
	-- captura pc_out na MESMA borda (subida) que atualiza o IR, mantendo
	-- os dois sincronizados.
	signal pc_out_sync        : std_logic_vector(31 downto 0) := (others => '0');

	-- NOTA: instanciacao DIRETA de entidade (em vez de "component" + "for
	-- ... use entity") em todo este arquivo -- Packages/pack.vhd tem uma
	-- declaracao de COMPONENT PC desatualizada (portas "load,enable" que
	-- nao existem mais no PC.vhd real, que usa "clear,PC_Ld,PC_Inc").
	-- Instanciacao direta contorna esse tipo de dessincronia por completo,
	-- checando o port map contra a entidade de verdade.

begin

	----------------------------------------------------------------------
	-- Unidade de Controle com HALT (UC_halt, 6 bits de opcode)
	----------------------------------------------------------------------
	UC_inst : entity work.UC_halt(Behavior)
		port map (
			clear       => reset,
			clock       => clock,
			instruction => ir_out(31 downto 26), -- 6 bits: opcode completo (HALT = 011000)
			IR_Ld       => c_ir_ld,
			PC_Inc      => c_pc_inc,
			ALU_2_DBus  => c_alu2dbus,
			DM_Rd       => c_dm_rd,
			DM_Wr       => c_dm_wr,
			PC_Ld_En    => c_pcldEn,
			Reg_2_IO    => c_reg2io,
			IO_2_Reg    => c_io2reg,
			Reg_Wr      => c_reg_wr,
			Stat_Wr     => c_stat_wr,
			DM_2_DBus   => c_dm2dbus
		);

	----------------------------------------------------------------------
	-- PC (Program Counter) -- FALLING_EDGE, increment=1 (endereco de palavra)
	----------------------------------------------------------------------
	PC_inst : entity work.PC(Behavior)
		generic map (increment => 1, WORDSIZE => 32)
		port map (
			clock    => clock,
			clear    => reset,
			PC_Ld    => pc_ld_int,
			PC_Inc   => c_pc_inc,
			DATA_IN  => jump_target,
			DATA_OUT => pc_out
		);

	jump_target <= "000000" & ir_out(25 downto 0);

	----------------------------------------------------------------------
	-- Memoria de instrucoes (so' leitura -- we amarrado em '0')
	----------------------------------------------------------------------
	sync_proc : process (clock)
	begin
		if rising_edge(clock) then
			pc_out_sync <= pc_out;
		end if;
	end process sync_proc;

	IM_inst : entity work.memory(comportamental)
		generic map (WORDSIZE => 32, BITS_OF_ADDR => BITS_ENDERECO_MEM, MIF_FILE => "fibonacci.mif")
		port map (
			clock   => clock,
			we      => '0',
			address => pc_out_sync(BITS_ENDERECO_MEM-1 downto 0),
			datain  => (others => '0'),
			dataout => im_dataout
		);

	----------------------------------------------------------------------
	-- IR (Instruction Register)
	----------------------------------------------------------------------
	IR_inst : entity work.reg(Behavior)
		generic map (WORDSIZE => 32)
		port map (
			clock   => clock,
			load    => c_ir_ld,
			clear   => reset,
			datain  => im_dataout,
			dataout => ir_out
		);

	----------------------------------------------------------------------
	-- Banco de registradores (duas leituras simultaneas, r0 fixo em zero --
	-- ja implementado em bank.vhd, reaproveitado do Laboratorio 6)
	----------------------------------------------------------------------
	BANK_inst : entity work.bank(comportamental)
		generic map (WORDSIZE => 32)
		port map (
			WR_EN    => c_reg_wr,
			RD_EN    => '1',
			clear    => reset,
			clock    => clock,
			WR_ADDR  => ir_out(25 downto 21),
			RD_ADDR1 => ir_out(20 downto 16),
			RD_ADDR2 => ir_out(15 downto 11),
			DATA_IN  => dbus_int,
			DATA_OUT1 => rs1,
			DATA_OUT2 => rs2
		);

	----------------------------------------------------------------------
	-- ALU
	----------------------------------------------------------------------
	ALU_inst : entity work.ALU(Behavior)
		generic map (WORDSIZE => 32)
		port map (
			A => rs1,
			B => rs2,
			Op => ir_out(27 downto 26),
			F => alu_f,
			Z => alu_z, C => alu_c, V => alu_v, N => alu_n
		);

	----------------------------------------------------------------------
	-- Registrador de status (32 bits, so' os 4 bits baixos tem significado:
	-- bit3=C, bit2=V, bit1=N, bit0=Z -- mesma ordem do stat_CVNZ de saida)
	----------------------------------------------------------------------
	status_in <= (31 downto 4 => '0') & alu_c & alu_v & alu_n & alu_z;

	STATUS_inst : entity work.reg(Behavior)
		generic map (WORDSIZE => 32)
		port map (
			clock   => clock,
			load    => c_stat_wr,
			clear   => reset,
			datain  => status_in,
			dataout => status_out
		);

	----------------------------------------------------------------------
	-- Memoria de dados (leitura e escrita) -- endereco = RSource1 (Rbase)
	-- DIRETO, sem passar pela ALU. O opcode de lw/sw codifica ALU_Op="11"
	-- (OR), mas isso NAO serve para calcular o endereco: em "lw Rd,Rbase"
	-- o campo Rs2 realmente cai nos bits sempre-zero da codificacao (o
	-- truque "A OR 0 = A" funciona), mas em "sw Rbase,Rdata" o campo Rs2
	-- e' o PROPRIO DADO a ser escrito (Rdata) -- "Rbase OR Rdata" NAO e'
	-- o endereco, contamina com os bits do dado (confirmado numericamente
	-- durante a depuracao: 102 OR 1 = 103, 103 OR 2 = 103, 104 OR 3 = 107,
	-- batendo exatamente com os enderecos errados observados). O
	-- resultado da ALU (ALU_Op="11") acaba sem uso funcional para lw/sw
	-- -- o endereco correto, valido para os dois casos (Rbase esta sempre
	-- em instruction[20:16], tanto para lw quanto sw), e' RSource1 direto.
	----------------------------------------------------------------------
	DM_inst : entity work.memory(comportamental)
		generic map (WORDSIZE => 32, BITS_OF_ADDR => BITS_ENDERECO_MEM, MIF_FILE => "dmemory.mif")
		port map (
			clock   => clock,
			we      => c_dm_wr,
			address => rs1(BITS_ENDERECO_MEM-1 downto 0),
			datain  => rs2,
			dataout => dm_dataout
		);

	----------------------------------------------------------------------
	-- Barramento de dados compartilhado (DBus): equivalente aos 3
	-- tri-states do esquematico original, reescrito como mux explicito
	-- (a UC garante que no maximo um destes sinais fica ativo por vez)
	----------------------------------------------------------------------
	dbus_int <= alu_f       when c_alu2dbus = '1' else
	            dm_dataout  when c_dm2dbus  = '1' else
	            IO_IN       when c_io2reg   = '1' else
	            (others => '0');

	----------------------------------------------------------------------
	-- Logica de desvio condicional (ver cabecalho para a derivacao)
	----------------------------------------------------------------------
	flag_selecionada <= status_out(to_integer(unsigned(ir_out(27 downto 26))));
	incondicional     <= ir_out(28) and ir_out(27) and ir_out(26);
	desvio_tomado      <= incondicional or (flag_selecionada xor ir_out(28));
	pc_ld_int          <= c_pcldEn and desvio_tomado;

	----------------------------------------------------------------------
	-- Saidas de topo (datapath)
	----------------------------------------------------------------------
	DBus               <= dbus_int;
	RSource1            <= rs1;
	RSource2            <= rs2;
	IO_OUT              <= rs1; -- "out Rx": Rx e' lido via Rs1 (ver comentario do montador)
	IM_address          <= pc_out;
	IM_instruction_out  <= im_dataout;
	instruction          <= ir_out;
	stat_CVNZ            <= status_out(3 downto 0);

	----------------------------------------------------------------------
	-- Saidas de topo (sinais de controle e monitoramento -- usados pelo
	-- mM/m1ps2vga e tambem uteis para depuracao via testbench/VCD)
	----------------------------------------------------------------------
	Pc_Ld       <= pc_ld_int;
	IR_Ld       <= c_ir_ld;
	Pc_Inc      <= c_pc_inc;
	ALU_2_DBus  <= c_alu2dbus;
	DM_Rd       <= c_dm_rd;
	DM_Wr       <= c_dm_wr;
	PC_Ld_En    <= c_pcldEn;
	Reg_2_IO    <= c_reg2io;
	IO_2_Reg    <= c_io2reg;
	Reg_Wr      <= c_reg_wr;
	Stat_Wr     <= c_stat_wr;
	DM_2_DBus   <= c_dm2dbus;

end architecture estrutural;
