--------------------------------------------------------------------------------
-- ball_logic.vhd -- Laboratorio 8, Questao 4
-- TEMPLATE PARA OS ALUNOS -- preencher os TODOs abaixo.
--
-- Esta e' a "logica pura" da bola: posicao, quique nas bordas, ciclo de
-- cor, rastro e limpeza da tela. NAO mexe com o vgacon diretamente -- a
-- casca (ball_vgacon.vhd, ja pronta, fornecida pelo professor) cuida disso.
--
-- Isso significa que da' pra testar 100% via simulacao (GHDL/ModelSim),
-- sem precisar de hardware nem de GUI -- use o tb_ball_logic.vhd fornecido
-- para se autoavaliar antes de gravar na placa.
--
-- Requisitos (ver enunciado da Questao 4):
--   1) A bola deixa um RASTRO de sua cor pelos pixels em que passa (nunca
--      apague os pixels antigos -- so escreva a posicao atual a cada
--      movimento).
--   2) Ao quicar em QUALQUER lateral, a bola muda de cor, circulando entre
--      as 7 cores disponiveis (nunca preto = "000").
--   3) Um pulso "limpar" (vindo de um push button, ja tratado pela casca)
--      apaga a tela inteira (escreve preto em todos os enderecos).
--------------------------------------------------------------------------------
library IEEE;
use IEEE.std_logic_1164.all;

entity ball_logic is
  generic (
    NUM_HORZ_PIXELS : natural := 128;
    NUM_VERT_PIXELS : natural := 96
  );
  port (
    clk27M         : in  std_logic;
    tick_movimento : in  std_logic;  -- pulso de 1 ciclo: avanca a bola uma posicao
    limpar         : in  std_logic;  -- pulso de 1 ciclo: inicia a varredura de limpeza

    write_enable   : out std_logic;
    write_addr     : out integer range 0 to NUM_HORZ_PIXELS * NUM_VERT_PIXELS - 1;
    data_in        : out std_logic_vector(2 downto 0);  -- "000"=preto, "001".."111"=as 7 cores

    limpando       : out std_logic  -- '1' enquanto a limpeza esta em andamento
  );
end entity ball_logic;

architecture comportamental of ball_logic is

  -- TODO: declare aqui os sinais que voce precisar: posicao (pos_x, pos_y),
  -- direcao (dx, dy), indice da cor atual, estado (movimento normal vs
  -- limpando) e um contador de endereco para a varredura de limpeza.
  --
  -- Dica: a paleta de 7 cores pode ser um array constante, por exemplo:
  --   type paleta_t is array (0 to 6) of std_logic_vector(2 downto 0);
  --   constant PALETA : paleta_t := ("001", "010", "011", "100", "101", "110", "111");

begin

  -- TODO: sinal "limpando" deve refletir se o estado atual e' de limpeza

  -- TODO: processo principal, sensivel a clk27M:
  --   * Se "limpar"='1' (e voce estiver em modo movimento normal): comece
  --     a varredura de limpeza (endereco 0, escrevendo preto em cada
  --     ciclo, avancando 1 endereco por vez ate cobrir NUM_HORZ_PIXELS *
  --     NUM_VERT_PIXELS - 1, depois volte ao modo normal com a bola numa
  --     posicao inicial de sua escolha).
  --
  --   * Se estiver em modo movimento normal e "tick_movimento"='1':
  --       - escreva write_addr = pos_y * NUM_HORZ_PIXELS + pos_x com a cor
  --         atual (isso e' o rastro -- nunca apague o pixel anterior, so
  --         escreva o novo)
  --       - calcule a proxima posicao (pos_x+dx, pos_y+dy)
  --       - se a proxima posicao X estourar os limites (0 ou
  --         NUM_HORZ_PIXELS-1), inverta dx e va para a proxima cor da
  --         paleta (indice+1 mod 7)
  --       - idem para Y e dy
  --       - atualize pos_x e pos_y

end architecture comportamental;
