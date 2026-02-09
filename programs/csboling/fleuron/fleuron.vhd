Library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.video_timing_pkg.all;
use work.core_pkg.all;
use work.all;

architecture fleuron of program_top is
    constant C_PROCESSING_DELAY_CLKS    : integer := 2;
    constant C_GLYPH_WIDTH_DATA_WIDTH  : integer := 3;
    constant C_GLYPH_MAX_WIDTH         : integer := 2 ** C_GLYPH_WIDTH_DATA_WIDTH;
    constant C_GLYPH_HEIGHT_DATA_WIDTH : integer := 3;
    constant C_GLYPH_MAX_HEIGHT        : integer := 2 ** C_GLYPH_HEIGHT_DATA_WIDTH;

    signal s_bypass_enable : std_logic;
    signal s_x_size        : unsigned(C_VIDEO_DATA_WIDTH - 1 downto 0);
    signal s_x_size_acc    : unsigned(C_VIDEO_DATA_WIDTH - 1 downto 0);
    signal s_y_size        : unsigned(C_VIDEO_DATA_WIDTH - 1 downto 0);
    signal s_y_size_acc    : unsigned(C_VIDEO_DATA_WIDTH - 1 downto 0);

    signal s_glyph_re     : std_logic;
    signal s_glyph_rdata  : std_logic_vector(7 downto 0);
    signal s_glyph_raddr  : std_logic_vector(8 downto 0);
    
    signal s_title_valid   : std_logic;
    signal s_title_luma    : unsigned(C_VIDEO_DATA_WIDTH - 1 downto 0);
    
    signal s_hsync_n_delayed      : std_logic;
    signal s_vsync_n_delayed      : std_logic;
    signal s_field_n_delayed      : std_logic;
    signal s_y_delayed            : std_logic_vector(C_VIDEO_DATA_WIDTH - 1 downto 0);
    signal s_u_delayed            : std_logic_vector(C_VIDEO_DATA_WIDTH - 1 downto 0);
    signal s_v_delayed            : std_logic_vector(C_VIDEO_DATA_WIDTH - 1 downto 0);
begin
    s_x_size <= unsigned(registers_in(0));
    s_y_size <= unsigned(registers_in(1));
  
    s_bypass_enable <= registers_in(6)(4);

    font_bram_inst : entity work.font_bram
      generic map (
        READ_MODE => 1 -- 512 8-bit cells
      )
      port map (
        WCLK  => clk,
        WCLKE => '0',
        WE    => '0',
        WADDR => (others => '0'),
        WDATA => (others => '0'),

        RCLK  => clk,
        RCLKE => '1',
        RE    => s_glyph_re,
        RDATA => s_glyph_rdata,
        RADDR => s_glyph_raddr
      );

    p_test_read : process(clk)
    begin
        if rising_edge(clk) then
          if data_in.avid = '0' then
            s_glyph_raddr <= (others => '0');
          else
            s_glyph_raddr <= std_logic_vector(unsigned(s_glyph_raddr) + 1);
            s_glyph_re <= '1';
            s_title_luma <= (others => '1') when s_glyph_rdata(0) = '1' else (others => '0');
            s_title_valid <= '1';
          end if;
        end if;
    end process p_test_read;
    
    p_bypass_delay : process (clk)
        -- Delay line types: arrays indexed 0 (newest) to DELAY_CLKS-1 (oldest)
        type t_sync_delay is array (0 to C_PROCESSING_DELAY_CLKS - 1) of std_logic;
        type t_data_delay is array (0 to C_PROCESSING_DELAY_CLKS - 1) of std_logic_vector(C_VIDEO_DATA_WIDTH - 1 downto 0);

        -- Shift register variables (initialized to safe defaults)
        variable v_hsync_delay : t_sync_delay := (others => '1');  -- Sync inactive high
        variable v_vsync_delay : t_sync_delay := (others => '1');  -- Sync inactive high
        variable v_field_delay : t_sync_delay := (others => '1');  -- Field inactive high
        variable v_y_delay     : t_data_delay := (others => (others => '0'));
        variable v_u_delay     : t_data_delay := (others => (others => '0'));
        variable v_v_delay     : t_data_delay := (others => (others => '0'));
    begin
        if rising_edge(clk) then
            -- Shift all delay lines: prepend new data, drop oldest
            -- This implements a FIFO structure where index 0 is newest
            v_hsync_delay := data_in.hsync_n & v_hsync_delay(0 to C_PROCESSING_DELAY_CLKS - 2);
            v_vsync_delay := data_in.vsync_n & v_vsync_delay(0 to C_PROCESSING_DELAY_CLKS - 2);
            v_field_delay := data_in.field_n & v_field_delay(0 to C_PROCESSING_DELAY_CLKS - 2);
            v_y_delay     := data_in.y       & v_y_delay(0 to C_PROCESSING_DELAY_CLKS - 2);
            v_u_delay     := data_in.u       & v_u_delay(0 to C_PROCESSING_DELAY_CLKS - 2);
            v_v_delay     := data_in.v       & v_v_delay(0 to C_PROCESSING_DELAY_CLKS - 2);

            -- Output the oldest values (index DELAY_CLKS-1)
            -- These are aligned with the processed video output
            s_hsync_n_delayed <= v_hsync_delay(C_PROCESSING_DELAY_CLKS - 1);
            s_vsync_n_delayed <= v_vsync_delay(C_PROCESSING_DELAY_CLKS - 1);
            s_field_n_delayed <= v_field_delay(C_PROCESSING_DELAY_CLKS - 1);
            s_y_delayed       <= v_y_delay(C_PROCESSING_DELAY_CLKS - 1);
            s_u_delayed       <= v_u_delay(C_PROCESSING_DELAY_CLKS - 1);
            s_v_delayed       <= v_v_delay(C_PROCESSING_DELAY_CLKS - 1);
        end if;
    end process p_bypass_delay;

    data_out.y <= std_logic_vector(s_title_luma) when s_bypass_enable = '0' else
                  s_y_delayed;
    data_out.u <= s_u_delayed;
    data_out.v <= s_v_delayed;

    data_out.avid <= s_title_valid;
    data_out.hsync_n <= s_hsync_n_delayed;
    data_out.vsync_n <= s_vsync_n_delayed;
    data_out.field_n <= s_field_n_delayed;

end architecture fleuron;
