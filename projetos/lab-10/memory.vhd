LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

-- Memoria generica do m1ps (IM e DM usam esta mesma entidade):
--   * escrita sincrona (borda de subida) quando we = '1';
--   * leitura assincrona;
--   * conteudo inicial carregado de MIF_FILE (atributo ram_init_file).
-- IM: instanciada com we = '0' (so' leitura). DM: leitura e escrita.
ENTITY memory IS
	GENERIC (
		WORDSIZE     : NATURAL := 8;
		BITS_OF_ADDR : NATURAL := 16;
		MIF_FILE     : STRING  := ""
	);
	PORT (
		clock, we : IN  STD_LOGIC;
		address   : IN  STD_LOGIC_VECTOR(BITS_OF_ADDR-1 DOWNTO 0);
		datain    : IN  STD_LOGIC_VECTOR(WORDSIZE-1 DOWNTO 0);
		dataout   : OUT STD_LOGIC_VECTOR(WORDSIZE-1 DOWNTO 0)
	);
END ENTITY memory;

ARCHITECTURE comportamental OF memory IS
	TYPE ram_type IS ARRAY (0 TO 2**BITS_OF_ADDR-1) OF STD_LOGIC_VECTOR(WORDSIZE-1 DOWNTO 0);
	SIGNAL ram : ram_type;
	ATTRIBUTE ram_init_file : STRING;
	ATTRIBUTE ram_init_file OF ram : SIGNAL IS MIF_FILE;
BEGIN
	escrita : PROCESS (clock)
	BEGIN
		IF rising_edge(clock) THEN
			IF we = '1' THEN
				ram(to_integer(unsigned(address))) <= datain;
			END IF;
		END IF;
	END PROCESS escrita;

	dataout <= ram(to_integer(unsigned(address)));
END ARCHITECTURE comportamental;
