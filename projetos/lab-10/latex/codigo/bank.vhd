LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY bank IS
	GENERIC (
		WORDSIZE : NATURAL := 32
	);
	PORT (
		WR_EN, RD_EN, clear, clock		: IN 	STD_LOGIC;
		WR_ADDR,
		RD_ADDR1, RD_ADDR2	: IN	STD_LOGIC_VECTOR (4 DOWNTO 0);
		DATA_IN		: IN	STD_LOGIC_VECTOR (WORDSIZE-1 DOWNTO 0);
		DATA_OUT1, DATA_OUT2	: OUT	STD_LOGIC_VECTOR (WORDSIZE-1 DOWNTO 0)
	);
END ENTITY bank;

ARCHITECTURE comportamental OF bank IS
	TYPE reg_array IS ARRAY (0 TO 31) OF STD_LOGIC_VECTOR (WORDSIZE-1 DOWNTO 0);
	SIGNAL regs : reg_array := (OTHERS => (OTHERS => '0'));

BEGIN
	escrita : PROCESS (clock, clear)
	BEGIN
		IF clear = '1' THEN
			regs <= (OTHERS => (OTHERS => '0'));
		ELSIF rising_edge(clock) THEN
			IF WR_EN = '1' AND unsigned(WR_ADDR) /= 0 THEN
				regs(to_integer(unsigned(WR_ADDR))) <= DATA_IN;
			END IF;
		END IF;
	END PROCESS escrita;

	DATA_OUT1 <= regs(to_integer(unsigned(RD_ADDR1))) WHEN RD_EN = '1'
	             ELSE (OTHERS => '0');
	DATA_OUT2 <= regs(to_integer(unsigned(RD_ADDR2))) WHEN RD_EN = '1'
	             ELSE (OTHERS => '0');
END ARCHITECTURE comportamental;
