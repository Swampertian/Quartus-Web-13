--------------------------------------------------------------------------------
-- vga_pll_SIM.vhd -- SUBSTITUTO de simulacao para vga_pll (definido dentro
-- de vgacon.vhd original), que usa a megafuncao "altpll" da Altera
-- (biblioteca altera_mf) -- essa biblioteca so existe dentro de uma
-- instalacao licenciada do Quartus/ModelSim-Altera, nao no GHDL.
--
-- Mesma interface de portas (inclk0, c0), mas so um passa-direto -- o
-- valor exato da razao de divisao (14/15, dando ~25.2MHz a partir de
-- 27MHz) nao importa para testar a LOGICA de escrita/leitura do
-- framebuffer, so a frequencia relativa dos contadores internos do
-- vgacon, que funcionam igual independente da frequencia exata.
--
-- NAO USE para sintese real -- use o vgacon.vhd original (fornecido, com
-- a vga_pll de verdade), sem modificacoes, no compile.tcl.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity vga_pll is
  port (
    inclk0 : in  std_logic := '0';
    c0     : buffer std_logic
  );
end entity vga_pll;

architecture sim of vga_pll is
begin
  c0 <= inclk0;
end architecture sim;
