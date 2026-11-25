library IEEE;
use IEEE.std_logic_1164.all;

entity ball_logic is
  generic (
    NUM_HORZ_PIXELS : natural := 128;
    NUM_VERT_PIXELS : natural := 96
  );
  port (
    clk27M         : in  std_logic;
    tick_movimento : in  std_logic;
    limpar         : in  std_logic;

    write_enable   : out std_logic;
    write_addr     : out integer range 0 to NUM_HORZ_PIXELS * NUM_VERT_PIXELS - 1;
    data_in        : out std_logic_vector(2 downto 0);

    limpando       : out std_logic
  );
end entity ball_logic;

architecture comportamental of ball_logic is
  constant W        : natural := NUM_HORZ_PIXELS;
  constant H        : natural := NUM_VERT_PIXELS;
  constant ULT_ADDR : natural := W * H - 1;

  constant X0 : natural := W / 2;
  constant Y0 : natural := H / 2;

  type paleta_t is array (0 to 6) of std_logic_vector(2 downto 0);
  constant PALETA : paleta_t := ("001", "010", "011", "100", "101", "110", "111");

  type estado_t is (MOVENDO, LIMPANDO_TELA);

  signal estado   : estado_t := MOVENDO;
  signal end_limp : integer range 0 to ULT_ADDR := 0;

  signal pos_x    : integer range 0 to W - 1 := X0;
  signal pos_y    : integer range 0 to H - 1 := Y0;
  signal dx, dy   : integer range -1 to 1 := 1;
  signal cor_idx  : integer range 0 to 6 := 0;

begin
  limpando <= '1' when estado = LIMPANDO_TELA else '0';

  process (clk27M)
    variable nx, ny : integer range -1 to W;
    variable quicou : boolean;
  begin
    if rising_edge(clk27M) then
      write_enable <= '0';

      case estado is
        when LIMPANDO_TELA =>
          write_enable <= '1';
          write_addr   <= end_limp;
          data_in      <= "000";
          if end_limp = ULT_ADDR then
            end_limp <= 0;
            estado   <= MOVENDO;
            pos_x    <= X0;
            pos_y    <= Y0;
            dx       <= 1;
            dy       <= 1;
            cor_idx  <= 0;
          else
            end_limp <= end_limp + 1;
          end if;

        when MOVENDO =>
          if limpar = '1' then
            end_limp <= 0;
            estado   <= LIMPANDO_TELA;

          elsif tick_movimento = '1' then
            write_enable <= '1';
            write_addr   <= pos_y * W + pos_x;
            data_in      <= PALETA(cor_idx);

            quicou := false;
            nx := pos_x + dx;
            ny := pos_y + dy;
            if nx < 0 or nx > W - 1 then
              dx     <= -dx;
              nx     := pos_x - dx;
              quicou := true;
            end if;
            if ny < 0 or ny > H - 1 then
              dy     <= -dy;
              ny     := pos_y - dy;
              quicou := true;
            end if;
            pos_x <= nx;
            pos_y <= ny;

            if quicou then
              if cor_idx = 6 then
                cor_idx <= 0;
              else
                cor_idx <= cor_idx + 1;
              end if;
            end if;
          end if;

      end case;
    end if;
  end process;

end architecture comportamental;
