--------------------------------------------------------------------------------
-- UC_halt.vhd -- Laboratorio 10, Trabalho 7
--
-- Copia de UC.vhd com suporte a instrucao HALT (opcode 011000, 0x60000000).
-- A entrada instruction passa de 3 para 6 bits: os 3 superiores decodificam
-- as instrucoes existentes exatamente como antes; os 3 inferiores
-- distinguem o HALT. Ao executar HALT a maquina fica presa no estado EX
-- (sem nenhum sinal de controle ativo) ate' um reset externo, que volta a
-- FETCH com PC=0.
--------------------------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
-- "Packages.Processor" original virou "work.Processor" -- o Quartus nao
-- tem uma biblioteca "Packages" separada (tudo fica em "work"). UC.vhd
-- PRECISA desta clause: o tipo states_UC (estados FETCH/DECODE/EX) esta
-- declarado dentro do pacote Processor (pack.vhd), nao localmente aqui.
USE work.Processor.ALL;

ENTITY UC_halt IS
	PORT (
		clear,
		clock			: IN	STD_LOGIC;
		instruction		: IN	STD_LOGIC_VECTOR (5 DOWNTO 0); -- opcode completo (6 bits)
		IR_Ld, PC_Inc, ALU_2_DBus, DM_Rd, DM_Wr, PC_Ld_En, Reg_2_IO, IO_2_Reg, Reg_Wr, Stat_Wr,
		DM_2_DBus		: OUT	STD_LOGIC		
	);
END ENTITY;

ARCHITECTURE Behavior OF UC_halt IS
	SIGNAL current_state : states_UC := FETCH;
BEGIN
	StateMachine:
	PROCESS (clear, clock, instruction, current_state)
	BEGIN
		IF (clear = '1') THEN
			IR_Ld		<= '0';
			PC_Inc		<= '0';
			ALU_2_DBus	<= '0';
			DM_Rd		<= '0';
			DM_Wr		<= '0';
			PC_Ld_En	<= '0';
			Reg_2_IO	<= '0';
			IO_2_Reg	<= '0';
			Reg_Wr		<= '0';
			Stat_Wr		<= '0';
			DM_2_DBus	<= '0';
			
			current_state <= FETCH;	
		ELSIF (clock'EVENT AND clock = '1') THEN
			IR_Ld		<= '0';
			PC_Inc		<= '0';
			ALU_2_DBus	<= '0';
			DM_Rd		<= '0';
			DM_Wr		<= '0';
			PC_Ld_En	<= '0';
			Reg_2_IO	<= '0';
			IO_2_Reg	<= '0';
			Reg_Wr		<= '0';
			Stat_Wr		<= '0';
			DM_2_DBus	<= '0';
			CASE current_state IS
			WHEN FETCH =>
				IR_ld		<= '1';
				PC_Inc		<= '1';
				
				current_state <= DECODE;
			WHEN DECODE =>
				current_state <= EX;
			WHEN EX =>
				CASE instruction(5 DOWNTO 3) IS
				WHEN "000" =>
					DM_Rd		<= '1';
					Reg_Wr		<= '1';
					DM_2_DBus	<= '1';
				WHEN "001" =>
					ALU_2_DBus	<= '1';
					Reg_Wr		<= '1';
					Stat_Wr		<= '1';
				WHEN "010" =>
					DM_Wr		<= '1';
				WHEN "011" =>
					-- HALT (opcode 011000): distinguido pelos 3 bits inferiores.
					-- Nenhum sinal de controle ativo; o estado e' forcado a
					-- permanecer em EX logo abaixo (so' o reset tira daqui).
				WHEN "100" =>
					IO_2_Reg	<= '1';
					Reg_Wr		<= '1';				
				WHEN "101" =>
				WHEN "110" =>
					Reg_2_IO	<= '1';
				WHEN OTHERS =>
					PC_Ld_En	<= '1';
				END CASE;
				IF instruction = "011000" THEN
					current_state <= EX;     -- HALT: preso no ciclo de execucao
				ELSE
					current_state <= FETCH;
				END IF;
			END CASE;
		END IF;
	END PROCESS;
END ARCHITECTURE;
