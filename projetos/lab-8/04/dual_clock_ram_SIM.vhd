--------------------------------------------------------------------------------
-- dual_clock_ram_SIM.vhd -- extraido de vgacon.vhd (arquivo original,
-- fornecido pelo curso) para uso SOMENTE em simulacao via GHDL, ja que o
-- GHDL exige que "dual_clock_ram" ja esteja analisado ANTES de vgacon.vhd
-- (referencia direta "entity work.dual_clock_ram"), e o arquivo original
-- tem vgacon definido PRIMEIRO no mesmo arquivo. Conteudo IDENTICO ao
-- original, so em arquivo separado.
--
-- NAO USE para sintese real -- use o vgacon.vhd original (fornecido),
-- sem modificacoes, no compile.tcl.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity dual_clock_ram is

  generic (
    MEMSIZE : natural);  
  port (
    read_clk, write_clk         : in  std_logic;  -- support different clocks
    data_in                     : in  std_logic_vector(2 downto 0);
    write_address, read_address : in  integer range 0 to MEMSIZE - 1;  
    we                          : in  std_logic;  -- write enable
    data_out                    : out std_logic_vector(2 downto 0));

end dual_clock_ram;

architecture behav of dual_clock_ram is
  -- we only want to address (store) MEMSIZE elements 
  subtype addr is integer range 0 to MEMSIZE - 1;
  type mem is array (addr) of std_logic_vector(2 downto 0);
  signal ram_block : mem;
  -- we don't care with read after write behavior (whether ram reads
  -- old or new data in the same cycle).
  -- NOTA: o atributo "ramstyle" original (dica de sintese do Quartus, sem
  -- efeito nenhum na simulacao) foi removido desta copia SOMENTE porque o
  -- GHDL rejeita a sintaxe "attribute X of NOME : entity" ao compilar este
  -- arquivo isoladamente (fora do contexto original). O vgacon.vhd real
  -- (usado na sintese) mantem o atributo original, sem modificacoes.
  attribute ram_init_file : string;
  attribute ram_init_file of ram_block : signal is "vga_mem.mif";

begin  -- behav

  -- purpose: Reads data from RAM
  -- type   : sequential
  -- inputs : read_clk, read_address
  -- outputs: data_out
  read: process (read_clk)
  begin  -- process read
    if read_clk'event and read_clk = '1' then  -- rising clock edge
      data_out <= ram_block(read_address);      
    end if;
  end process read;

  -- purpose: Writes data to RAM
  -- type   : sequential
  -- inputs : write_clk, write_address
  -- outputs: ram_block
  write: process (write_clk)
  begin  -- process write
    if write_clk'event and write_clk = '1' then  -- rising clock edge
      if we = '1' then
        ram_block(write_address) <= data_in;
      end if;      
    end if;
  end process write;

end behav;
