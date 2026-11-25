library IEEE;
use IEEE.std_logic_1164.all;

entity ball_vgacon is
  generic (
    NUM_HORZ_PIXELS : natural := 128;
    NUM_VERT_PIXELS : natural := 96;
    TICKS_POR_MOV   : natural := 450_000
  );
  port (
    clk27M     : in  std_logic;
    rstn_botao : in  std_logic;
    red        : out std_logic_vector(3 downto 0);
    green      : out std_logic_vector(3 downto 0);
    blue       : out std_logic_vector(3 downto 0);
    hsync      : out std_logic;
    vsync      : out std_logic
  );
end entity ball_vgacon;

architecture estrutural of ball_vgacon is
  signal cont_tick      : integer range 0 to TICKS_POR_MOV - 1 := 0;
  signal tick_movimento : std_logic := '0';

  signal botao_sync     : std_logic_vector(2 downto 0) := (others => '1');
  signal limpar         : std_logic := '0';

  signal write_enable   : std_logic;
  signal write_addr     : integer range 0 to NUM_HORZ_PIXELS * NUM_VERT_PIXELS - 1;
  signal data_in        : std_logic_vector(2 downto 0);
  signal limpando       : std_logic;
  signal vga_clk        : std_logic;

begin
  gera_tick : process (clk27M)
  begin
    if rising_edge(clk27M) then
      if cont_tick = TICKS_POR_MOV - 1 then
        cont_tick      <= 0;
        tick_movimento <= '1';
      else
        cont_tick      <= cont_tick + 1;
        tick_movimento <= '0';
      end if;
    end if;
  end process gera_tick;

  trata_botao : process (clk27M)
  begin
    if rising_edge(clk27M) then
      botao_sync <= botao_sync(1 downto 0) & rstn_botao;
      if botao_sync(2) = '1' and botao_sync(1) = '0' then
        limpar <= '1';
      else
        limpar <= '0';
      end if;
    end if;
  end process trata_botao;

  logica : entity work.ball_logic
    generic map (
      NUM_HORZ_PIXELS => NUM_HORZ_PIXELS,
      NUM_VERT_PIXELS => NUM_VERT_PIXELS
    )
    port map (
      clk27M         => clk27M,
      tick_movimento => tick_movimento,
      limpar         => limpar,
      write_enable   => write_enable,
      write_addr     => write_addr,
      data_in        => data_in,
      limpando       => limpando
    );

  vga : entity work.vgacon
    generic map (
      NUM_HORZ_PIXELS => NUM_HORZ_PIXELS,
      NUM_VERT_PIXELS => NUM_VERT_PIXELS
    )
    port map (
      clk27M       => clk27M,
      rstn         => '1',
      write_clk    => clk27M,
      write_enable => write_enable,
      write_addr   => write_addr,
      data_in      => data_in,
      vga_clk      => vga_clk,
      red          => red,
      green        => green,
      blue         => blue,
      hsync        => hsync,
      vsync        => vsync
    );

end architecture estrutural;
