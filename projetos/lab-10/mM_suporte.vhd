--------------------------------------------------------------------------------
-- mM_suporte.vhd -- Laboratorio 10, m1ps -- modulos de suporte do monitor mM/VGA
--
-- Consolidado num UNICO arquivo, na ordem de dependencia correta (freqdiv,
-- counter, flopar, mux2, mux2to1, ram, rom, bin2hexascii, vga_timing,
-- vga_text_mode, m1ps2vga, mM), a partir dos arquivos originais separados
-- do pacote do curso. Motivo: o Quartus nao demonstrou respeitar
-- confiavelmente a ordem de analise de arquivos separados especificada
-- via VHDL_FILE no compile.tcl (erro real: "design library work does not
-- contain primary unit vga_timing" mesmo com vga_timing.vhd listado ANTES
-- de vga_text_mode.vhd no script) -- dentro de um UNICO arquivo, a ordem
-- de analise e' SEMPRE de cima para baixo, sem nenhuma ambiguidade
-- possivel, o que elimina esse problema por completo.
--
-- Cada modulo original mantem sua propria declaracao de entidade e
-- arquitetura inalteradas (so as clausulas "library/use" no topo de cada
-- um, e os bindings internos, foram ajustados ao longo da depuracao deste
-- laboratorio -- ver o historico de correcoes nos comentarios de cada
-- secao abaixo).
--------------------------------------------------------------------------------



--------------------------------------------------------------------------------
-- Modulo original: freqdiv.vhd
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity freqdiv is
	generic (DIV : natural := 2);
	port (
		clk : in std_logic;
		reset : in std_logic;
		clk_out : out std_logic
	);
end freqdiv;

architecture behavior of freqdiv is
	signal count : natural range 0 to DIV-1;
	signal tmpclk : std_logic;
	
begin
	process(reset, clk)
	begin
		if reset = '1' then
			count <= 0;
			tmpclk <= '0';
		elsif clk'event and clk = '0' then
			count <= count + 1;
			if count = DIV-1 then
				count <= 0;
				tmpclk <= not tmpclk; 
			end if;
		end if;
	end process;
	
	clk_out <= tmpclk;
end behavior;

--------------------------------------------------------------------------------
-- Modulo original: counter.vhd
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity counter is
	generic (
		nmax : natural := 128
	);
	port(	
		clk : in std_logic;
		reset : in std_logic;
		recount : in std_logic;
		encount : in std_logic;
		n : out natural range 0 to nmax;
		onmax : out std_logic
    );
end counter;

architecture a_counter of counter is
	signal nn : natural range 0 to nmax;
begin

	process (clk, reset)		
	begin
		if reset = '1' then
			nn <= 0;
		elsif clk'event and clk = '1' then
			if recount = '1' then
				nn <= 0;
			elsif encount = '1' then
				nn <= nn + 1;
			end if;
		end if;
	end process;
	
	onmax <= '1' when nn = nmax else '0';
	n <= nn;

end a_counter;

--------------------------------------------------------------------------------
-- Modulo original: flopar.vhd
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity flopar is
    generic(
		width: natural := 32
	);
    port(
		clk, reset: in std_logic;
        d: in  std_logic_vector(width-1 downto 0);
        q: out std_logic_vector(width-1 downto 0));
end flopar;

architecture a_flopar of flopar is
begin
    process(clk, reset) begin
		if reset = '1' then
			q <= (others => '0');
        elsif clk'event and clk = '1' then
            q <= d;
        end if;
    end process;
end a_flopar;


--------------------------------------------------------------------------------
-- Modulo original: mux2.vhd
--------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.all;
entity mux2 is -- two-input multiplexer
    generic(width: integer);
    port(d0, d1: in  STD_LOGIC_VECTOR(width-1 downto 0);
         s:      in  STD_LOGIC;
         y:      out STD_LOGIC_VECTOR(width-1 downto 0));
end mux2;

architecture a_mux2 of mux2 is
begin
    y <= d0 when s = '0' else d1;
end a_mux2;


--------------------------------------------------------------------------------
-- Modulo original: mux2to1.vhd
--------------------------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY mux2to1 IS
	GENERIC (
		LARGE	: NATURAL := 32
	);	
	PORT (
		INPUTA,
		INPUTB	: IN STD_LOGIC_VECTOR (LARGE-1 DOWNTO 0);
		CHOICE	: IN STD_LOGIC;
		OUTPUT	: OUT STD_LOGIC_VECTOR (LARGE-1 DOWNTO 0)
	);
END ENTITY;

ARCHITECTURE structural OF mux2to1 IS
BEGIN
	OUTPUT <= INPUTA WHEN CHOICE = '0' ELSE INPUTB;
END ARCHITECTURE;

--------------------------------------------------------------------------------
-- Modulo original: ram.vhd
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ram is
    generic(
		depth : natural := 12;
		width: natural := 32;
		init_file : string := ""
	);
    port(
		clk : in std_logic;
        memwrite:  in std_logic;
        ra, wa : in std_logic_vector(depth-1 downto 0);
        writedata : in std_logic_vector(width-1 downto 0);
        memdata : out std_logic_vector(width-1 downto 0)
	);
end ram;

architecture a_ram of ram is
	-- NOTA (mesma limitacao ja encontrada em memory.vhd): "2**depth-1"
	-- direto como bound do array falha no GHDL (VHDL-93). Isolar numa
	-- constante resolve -- sintetiza normal no Quartus de qualquer forma.
	constant NUM_PALAVRAS : natural := 2**depth;
	type mem_type is array (0 to NUM_PALAVRAS-1) of std_logic_vector(width-1 downto 0);
	attribute ram_init_file : string;
	
	signal data : mem_type;
	signal read_a : std_logic_vector(depth-1 downto 0);
	attribute ram_init_file of data : signal is init_file;	
begin
	
	process(clk)
		begin
			if clk'event and clk = '1' then
				if memwrite = '1' then
					data(to_integer(unsigned(wa))) <= writedata;
				end if;
				read_a <= ra;
			end if;
		end process;
	memdata <= data(to_integer(unsigned(read_a)));
	
end a_ram;

--------------------------------------------------------------------------------
-- Modulo original: rom.vhd
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity rom is
	generic (
		depth : natural := 12;
		width : natural := 32; 
		init_file : string := ""
	);
	port(
      clk : in std_logic;
      adr: in std_logic_vector(depth-1 downto 0);
      memdata: out std_logic_vector(width-1 downto 0)
      );
end rom;

architecture a_rom of rom is
	-- NOTA: mesma limitacao do GHDL ja encontrada em memory.vhd/ram.vhd.
	constant NUM_PALAVRAS : natural := 2**depth;
	type mem_type is array (0 to NUM_PALAVRAS-1) of std_logic_vector(width-1 downto 0);
	attribute ram_init_file : string;
	
	signal data : mem_type;
	attribute ram_init_file of data : signal is init_file;	
	signal read_a : std_logic_vector(depth-1 downto 0);
begin
	
	process(clk)
	begin
      if clk'event and clk = '1' then
		read_a <= adr;
      end if;
	end process;
	memdata <= data(to_integer(unsigned(read_a)));

end a_rom;

--------------------------------------------------------------------------------
-- Modulo original: bin2hexascii.vhd
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity bin2hexascii is
  port (bin   : in std_logic_vector(3 downto 0);
        ascii : out std_logic_vector(7 downto 0));
end bin2hexascii;

architecture behavior of bin2hexascii is
begin
  with bin select 
    ascii    <= x"30" when "0000", --zero
                x"31" when "0001", --um
                x"32" when "0010", --dois
                x"33" when "0011", --tres
                x"34" when "0100", --quarto
                x"35" when "0101", --cinco
                x"36" when "0110", --seis
                x"37" when "0111", --sete
                x"38" when "1000", --oito
                x"39" when "1001", --nove
                x"41" when "1010", --a
                x"42" when "1011", --b
                x"43" when "1100", --c
                x"44" when "1101", --d
                x"45" when "1110", --e
                x"46" when others; --f (inclui "1111" e valores nao-binarios)
end behavior;

--------------------------------------------------------------------------------
-- Modulo original: vga_timing.vhd
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity vga_timing is
	port(
		clk : in std_logic;
		reset : in std_logic;
		HS : out std_logic;
		VS : out std_logic;
		pixel_x : out std_logic_vector(9 downto 0);
		pixel_y : out std_logic_vector(9 downto 0);
		last_column : out std_logic;
		last_row : out std_logic;
		blank : out std_logic
		);
end vga_timing;

architecture behavior of vga_timing is
	signal column : integer range 0 to 799;
	signal row : integer range 0 to 520;	
	signal new_row: std_logic;
	signal tmp_last_column, tmp_last_row, tmp_blank : std_logic_vector(1 downto 0);
	signal column_slv, row_slv : std_logic_vector(9 downto 0);
	
begin
	
	-----------------------------
	----- Horizontal sync  ------
	-----------------------------
	process(reset, clk)
	begin
		if reset = '1' then
			column <= 0;
		elsif clk'event and clk = '1' then
			column <= column + 1;
			if column = 799 then
				column <= 0;
			end if;
		end if;
	end process;
	
	process(reset, clk)
	begin
		if reset = '1' then
			HS <= '1';
		elsif clk'event and clk = '1' then
			HS <= '1';
			if column > 654 and column < 751 then
				HS <= '0';
			end if;
		end if;
	end process;
	
	-----------------------------
	-----  Vertical sync   ------
	-----------------------------
	new_row <= '1' when column = 799 else '0';
	process(reset, clk)
	begin
		if reset = '1' then
			row <= 0;
		elsif clk'event and clk = '1' then
			if new_row = '1' then
				row <= row + 1;
				if row = 520 then
					row <= 0;
				end if;
			end if;
		end if;
	end process;
	
	process(reset, clk)
	begin
		if reset = '1' then
			VS <= '1';
		elsif clk'event and clk = '1' then
			VS <= '1';
			if  (row = 489 and new_row = '1') or 
				(row = 490) or 
				(row = 491 and new_row = '0') then
				VS <= '0';
			end if;
		end if;
	end process;
	
	-----------------------------
	-----     Outputs      ------
	-----------------------------
	tmp_last_column(1) <= '1' when column = 639 else '0';
	tmp_last_row(1) <= '1' when row = 479 else '0';
	tmp_blank(1) <= '1' when (column > 639 or row > 479) else '0';
	-- NOTA: VHDL-93/GHDL nao aceita expressao inline como actual de port
	-- map em certos contextos -- sinais intermediarios resolvem (mesma
	-- licao ja aplicada em varios labs anteriores do curso).
	column_slv <= std_logic_vector(to_unsigned(column, 10));
	row_slv    <= std_logic_vector(to_unsigned(row, 10));
	-- Instanciacao DIRETA de entidade (nao component+binding) -- ver nota
	-- em vga_text_mode.vhd sobre a ordem de analise do Quartus.
	CLK1_X: entity work.flopar(a_flopar) generic map(10) port map(clk, reset, column_slv, pixel_x);
	CLK1_Y: entity work.flopar(a_flopar) generic map(10) port map(clk, reset, row_slv, pixel_y);
	CLK1_LCOL: entity work.flopar(a_flopar) generic map(1) port map(clk, reset, tmp_last_column(1 downto 1), tmp_last_column(0 downto 0));
	CLK1_LROW: entity work.flopar(a_flopar) generic map(1) port map(clk, reset, tmp_last_row(1 downto 1), tmp_last_row(0 downto 0));
	CLK1_BLANK: entity work.flopar(a_flopar) generic map(1) port map(clk, reset, tmp_blank(1 downto 1), tmp_blank(0 downto 0));
	blank <= tmp_blank(0);
	last_column <= tmp_last_column(0);
	last_row <= tmp_last_row(0);

end behavior;

--------------------------------------------------------------------------------
-- Modulo original: vga_text_mode.vhd
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_unsigned.all;
use work.Processor.all; -- Quartus poe tudo em 'work' por padrao (sem biblioteca 'Packages' separada)

entity vga_text_mode is
	generic (
		init_file1 : string := "";
		init_file2 : string := ""
	);	
	port(
		clk : in std_logic;
		reset : in std_logic;
		write: in std_logic_vector(1 downto 0);
		showmem : in std_logic;
		wa : in std_logic_vector(11 downto 0);
		wd : in std_logic_vector(7 downto 0);
		HS : out std_logic;
		VS : out std_logic;
		blank : out std_logic;
		column : out std_logic_vector(6 downto 0);
		row : out std_logic_vector(5 downto 0);
		pixel : out std_logic
	);
end vga_text_mode;

architecture a_vga_text_mode of vga_text_mode is
	-- references
	signal ra : std_logic_vector(11 downto 0);
	signal rd, rd0, rd1 : std_logic_vector(7 downto 0);
	signal rom_adr : std_logic_vector(10 downto 0);
	signal data : std_logic_vector(7 downto 0);
	signal memwrite : std_logic_vector(1 downto 0);
	
	-- auxiliaries
	signal pixel_x, pixel_y : std_logic_vector(9 downto 0);
	signal x_relative : integer range 0 to 7;
	signal y_relative : std_logic_vector(7 downto 0);
		
	-- delaying signals
	signal d1_x, d2_x, d1_y, d2_y : std_logic_vector(9 downto 0);
	signal tmp_HS, tmp_VS, tmp_blank, tmp_readnwrite : std_logic_vector(2 downto 0);
begin
	
	-- wiring -- instanciacao DIRETA de entidade (nao component+binding):
	-- o Quartus, ao processar "for LABEL : componente use entity work.X",
	-- exige que X ja' tenha sido analisado ANTES, na ordem em que os
	-- arquivos aparecem no projeto -- e essa ordem NAO e' garantida ser a
	-- que especificamos no compile.tcl (parece seguir ordem alfabetica,
	-- onde "vga_text_mode.vhd" vem antes de "vga_timing.vhd"). Instanciacao
	-- direta e' resolvida por dependencia na elaboracao, nao por ordem de
	-- analise sequencial -- muito mais robusta.
	VGA_SYNC: entity work.vga_timing(behavior)
		port map(clk, reset, tmp_HS(0), tmp_VS(0), pixel_x, pixel_y, blank => tmp_blank(0)); 
			
	VGA_MEMORY1: entity work.ram(a_ram)
		generic map(12, 8, init_file1)
		port map(clk, write(0), ra, wa, wd, rd0);
		
	VGA_MEMORY2: entity work.ram(a_ram)
		generic map(12, 8, init_file2)
		port map(clk, write(1), ra, wa, wd, rd1);
	
	FONT_MEMORY: entity work.rom(a_rom)
		generic map(11, 8, "font.mif")
		port map(clk, rom_adr, data);
	
	-- choosing screen
	rd <= rd0 when showmem = '0' else rd1;
	
	-- delaying signals
	CLK1_X: entity work.flopar(a_flopar) generic map(10) port map(clk, reset, pixel_x, d1_x);
	CLK2_X: entity work.flopar(a_flopar) generic map(10) port map(clk, reset, d1_x, d2_x);
	CLK1_Y: entity work.flopar(a_flopar) generic map(10) port map(clk, reset, pixel_y, d1_y);
	CLK2_Y: entity work.flopar(a_flopar) generic map(10) port map(clk, reset, d1_y, d2_y);
	CLK1_BLANK: entity work.flopar(a_flopar) generic map(1) port map(clk, reset, tmp_blank(0 downto 0), tmp_blank(1 downto 1));
	CLK2_BLANK: entity work.flopar(a_flopar) generic map(1) port map(clk, reset, tmp_blank(1 downto 1), tmp_blank(2 downto 2));
	CLK1_HS: entity work.flopar(a_flopar) generic map(1) port map(clk, reset, tmp_HS(0 downto 0), tmp_HS(1 downto 1));
	CLK2_HS: entity work.flopar(a_flopar) generic map(1) port map(clk, reset, tmp_HS(1 downto 1), tmp_HS(2 downto 2));
	CLK1_VS: entity work.flopar(a_flopar) generic map(1) port map(clk, reset, tmp_VS(0 downto 0), tmp_VS(1 downto 1));
	CLK2_VS: entity work.flopar(a_flopar) generic map(1) port map(clk, reset, tmp_VS(1 downto 1), tmp_VS(2 downto 2));
	
	-- define character's pixel
	ra <= (pixel_y(8 downto 4) & "0000000") + pixel_x(9 downto 3);
	y_relative <= "0000" & d1_y(3 downto 0); 
	rom_adr <= (rd(6 downto 0) & "0000") + y_relative;	
	x_relative <= to_integer(unsigned(d2_x(2 downto 0)));
	
	-- drive outputs
	pixel <= data(7 - x_relative);
	blank <= tmp_blank(2);
	HS <= tmp_HS(2);
	VS <= tmp_VS(2);
	column <= d2_x(9 downto 3);
	row <= d2_y(9 downto 4);
	
end a_vga_text_mode;

--------------------------------------------------------------------------------
-- Modulo original: m1ps2vga.vhd
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.numeric_std.all;
use work.Processor.all; -- Quartus poe tudo em 'work' por padrao (sem biblioteca 'Packages' separada)

entity m1ps2vga is
    port(
        clk : in std_logic;
        reset : in std_logic;
        start : in std_logic;
        pc, ir, dbus, rs1, rs2 : in std_logic_vector(31 downto 0); 
        stat : in std_logic_vector(3 downto 0);
        pcld, pcinc, irwr, regwr, statwr, dmwr, dmrd, dm2dbus,
			alu2dbus, reg2io, io2reg : in std_logic;
        aluop : in std_logic_vector(1 downto 0);
		memdata : in std_logic_vector(31 downto 0);
		regdata : in std_logic_vector(31 downto 0);
		
		vgawrite : out std_logic_vector(1 downto 0);
		vgawa : out std_logic_vector(11 downto 0);
		vgawd : out std_logic_vector(7 downto 0);
		memraddr : out std_logic_vector(7 downto 0);
		regaddr : out std_logic_vector(4 downto 0)
    );
end m1ps2vga;

architecture a_m1ps2vga of m1ps2vga is
    type state_type is (IDLE, SIGNALCOPY, REGFETCH, REGCOPY, GENERALCOPY, MEMFETCH, MEMCOPY);
    
    signal y, y_next : state_type;
    signal ctrl : std_logic_vector(0 to 12);
    signal general : std_logic_vector(159 downto 0);
    signal bin : std_logic_vector(3 downto 0);
    signal vvgawa : std_logic_vector(11 downto 0);
    signal vvgawd : std_logic_vector(7 downto 0);
    signal vvgawrite : std_logic_vector(1 downto 0);
	signal gword : std_logic_vector(31 downto 0);
    
    signal i : natural range 0 to 26;
    signal j : natural range 0 to 8;
    signal k : natural range 0 to 7;
    
    signal i_recount, i_encount, j_recount, j_encount, k_recount,
		k_encount : std_logic;
    
begin
    
    -- decoding binary to hexadecimal characters -- instanciacao DIRETA de
    -- entidade (nao component+binding), ver nota em vga_text_mode.vhd
	DECODER: entity work.bin2hexascii(behavior)
		port map(bin, vvgawd);
	
	-- counters	
	COUNTER_I: entity work.counter(a_counter)
		generic map(26)
		port map(clk, reset, i_recount, i_encount, i);
	
	COUNTER_J: entity work.counter(a_counter)
		generic map(8)
		port map(clk, reset, j_recount, j_encount, j);
		
	COUNTER_K: entity work.counter(a_counter)
		generic map(7)
		port map(clk, reset, k_recount, k_encount, k);	
    
    -- control signals
    ctrl <= pcld & pcinc & irwr & regwr & statwr & dmwr & dmrd & dm2dbus &
			alu2dbus & reg2io & io2reg & aluop(1) & aluop(0);
            
    -- general signals
    general <= rs2 & rs1 & dbus & ir & pc; 
    
    -- changing state
    process (clk, reset)
    begin  
		if reset = '1' then
			y <= IDLE;
        elsif clk'event and clk = '1' then
            y <= y_next;
        end if;
    end process;
    
    -- choosing state
    process (start, y, ctrl, general, regdata, memdata, stat, i, j, k, gword)
    begin
		bin <= (others => '-');
		vvgawa <= (others => '-');
		regaddr <= (others => '-');
		memraddr <= (others => '-');
		gword <= (others => '-');
		i_recount <= '0';
		j_recount <= '0';
		k_recount <= '0';
		i_encount <= '0';
		j_encount <= '0';
		k_encount <= '0';
		vvgawrite <= "00";
		y_next <= y;
        case y is
            when IDLE =>
				i_recount <= '1';
				j_recount <= '1';
				k_recount <= '1';
                if start = '1' then
                    y_next <= SIGNALCOPY;
                end if;
            when SIGNALCOPY =>
                vvgawa <= std_logic_vector(to_unsigned((8 + i)*128 + 9 + 23*j + k, 12)); 
                bin <= "000" & ctrl(j*4 + i + k);
                vvgawrite <= "01";
				i_encount <= '1';
				if k = 1 then
					i_recount <= '1';
					j_recount <= '1';
					k_recount <= '1';
					y_next <= REGFETCH;	
                elsif i = 3 then
                    i_recount <= '1';
					j_encount <= '1';
                    if j = 2 then
						i_encount <= '0';
						j_encount <= '0';
						k_encount <= '1';
						i_recount <= '0';
					else 
                    end if;
                end if;
            when REGFETCH =>
				regaddr <= std_logic_vector(to_unsigned(j*8+i, 5)); 
                y_next <= REGCOPY;
                k_recount <= '1';
                if i = 8 then
                    i_recount <= '1';
                    j_encount <= '1';
                    if j = 3 then
                        j_recount <= '1';
                        y_next <= GENERALCOPY;
                    end if;
                end if;
            when REGCOPY =>
                vvgawa <= std_logic_vector(to_unsigned((14 + i)*128 + 5 + 19*j + k, 12));
                bin <= regdata((7-k)*4 + 3 downto (7-k)*4);
                vvgawrite <= "01";
                k_encount <= '1';
                if k = 7 then
					i_encount <= '1';
                    y_next <= REGFETCH;
                end if;
            when GENERALCOPY =>
                vvgawa <= std_logic_vector(to_unsigned((3 + i)*128 + 7 + 17*j + k, 12));
                gword <= general((j*3 + i)*32 + 31  downto (j*3 + i)*32);
				bin <= gword((7-k)*4 + 3 downto (7-k)*4);
                vvgawrite <= "01";
                k_encount <= '1';
                if i = 2 and j = 1 then
					i_recount <= '1';
					j_recount <= '1';
					bin <= stat;
					y_next <= MEMFETCH;
				elsif k = 7 then
                    i_encount <= '1';
                    k_recount <= '1';
                    if i = 2 then
                        i_recount <= '1';
                        j_encount <= '1';
                    end if;
                end if;
            when MEMFETCH =>
				memraddr <= std_logic_vector(to_unsigned(i*8 + j, 8));
				y_next <= MEMCOPY;
				k_recount <= '1';
				if j = 8 then
					j_recount <= '1';
					i_encount <= '1';
					if i = 26 then
						i_recount <= '1';
						y_next <= IDLE;
					end if;
				end if;
			when MEMCOPY =>
				vvgawa <= std_logic_vector(to_unsigned((3 + i)*128 + 6 + 9*j + k, 12));
				bin <= memdata((7-k)*4+3 downto (7-k)*4);
				vvgawrite <= "10";
				k_encount <= '1';
				if k = 7 then
					y_next <= MEMFETCH;
					j_encount <= '1';
				end if;
        end case;
    end process;
	
	-- driving outputs
	vgawa <= vvgawa;
	vgawd <= vvgawd;
	vgawrite <= vvgawrite;
    
	

end a_m1ps2vga;

--------------------------------------------------------------------------------
-- Modulo original: mM.vhd
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.Processor.all; -- Quartus poe tudo em 'work' por padrao (sem biblioteca 'Packages' separada)

-- wordsize: 32 bits
-- mem address bits: 8 bits (256 words)
-- two screens
entity mM is
	generic(
		dm_init : string := ""
	);
	port(
		clk  : in std_logic;
		reset : in std_logic;
		pc, ir, dbus, rs1, rs2 : in std_logic_vector(31 downto 0);
		stat : in std_logic_vector(3 downto 0);
		pcld, pcinc, irwr, regwr, statwr, dmwr, dmrd, dm2dbus,
			alu2dbus, reg2io, io2reg : in std_logic;
		aluop : in std_logic_vector(1 downto 0);
		showscreen : in std_logic;
		vgaHS, vgaVS, vgablank, vgapixel : out std_logic;
		vgacolumn : out std_logic_vector(6 downto 0);
		vgarow : out std_logic_vector(5 downto 0)
	);
end mM;

architecture a_mM of mM is
	
	-- SHADOW RAM's signals
	signal memraddr : std_logic_vector(7 downto 0);
	signal memdata : std_logic_vector(31 downto 0);

	-- SHADOW BANK's signals
	signal regaddr : std_logic_vector(4 downto 0);
	signal regdata : std_logic_vector(31 downto 0);
	
	-- VGA's signals
	signal vgawrite : std_logic_vector (1 downto 0);
	signal vgawa : std_logic_vector(11 downto 0);
	signal vgawd : std_logic_vector(7 downto 0);
	
begin

	-- Instanciacao DIRETA de entidade (nao component+binding) -- ver nota
	-- em vga_text_mode.vhd sobre a ordem de analise do Quartus.
	SHADOW_RAM: entity work.ram(a_ram)
		generic map(8, 32, dm_init)
		port map(clk, dmwr, memraddr, rs1(7 downto 0), rs2, memdata);
		
	SHADOW_BANK: entity work.bank(comportamental)
		generic map(32)
		port map(regwr, '1', reset, clk, ir(25 downto 21), regaddr, 
			(others => '0'), dbus, regdata);
	
	VGA_CONTROL: entity work.vga_text_mode(a_vga_text_mode)
		generic map("layout_geral.mif", "layout_mem.mif")
		port map(clk, reset, vgawrite, showscreen, vgawa, vgawd, 
			vgaHS, vgaVS, vgablank, vgacolumn, vgarow, vgapixel);
			
	m1ps_2_VGA: entity work.m1ps2vga(a_m1ps2vga)
	port map(clk, reset, '1', pc, ir, dbus, rs1, rs2, stat, pcld, pcinc, irwr, regwr, statwr, dmwr, 
		dmrd, dm2dbus, alu2dbus, reg2io, io2reg, aluop, memdata, regdata, vgawrite, 
		vgawa, vgawd, memraddr, regaddr);
			
end a_mM;
