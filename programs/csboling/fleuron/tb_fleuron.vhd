library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library vunit_lib;
context vunit_lib.vunit_context;

library rtl_lib;
use rtl_lib.video_stream_pkg.all;
use rtl_lib.video_timing_pkg.all;
use rtl_lib.core_pkg.all;

library work;
use work.all;

entity tb_fleuron is
  generic (runner_cfg : string);
end entity;

architecture tb of tb_fleuron is

  -- Clock period
  constant C_CLK_PERIOD : time := 13.5 ns;  -- ~74.25 MHz for 720p/1080i
  constant C_BIT_DEPTH  : integer := 10;

  -- DUT signals
  signal clk     : std_logic := '0';
  signal i_registers : t_spi_ram;
  signal i_data  : t_video_stream_yuv444_30b;
  signal o_data  : t_video_stream_yuv444_30b;

  -- Test control
  signal test_done : boolean := false;

begin

  -- Clock generation
  clk <= not clk after C_CLK_PERIOD/2 when not test_done;

  -- Device Under Test
  dut: entity rtl_lib.program_top
    port map (
      clk      => clk,
      registers_in => i_registers,
      data_in  => i_data,
      data_out => o_data
    );

  -- Main test process
  main: process
    procedure send_yuv444(
      constant y_val  : integer;
      constant u_val  : integer;
      constant v_val  : integer;
      constant avid   : std_logic
    ) is
    begin
      i_data.y    <= std_logic_vector(to_unsigned(y_val, C_BIT_DEPTH));
      i_data.u    <= std_logic_vector(to_unsigned(u_val, C_BIT_DEPTH));
      i_data.v    <= std_logic_vector(to_unsigned(u_val, C_BIT_DEPTH));
      i_data.avid <= avid;
      wait for C_CLK_PERIOD;
      wait for C_CLK_PERIOD;
    end procedure;

    variable expected_y, expected_u, expected_v : integer;

  begin
    test_runner_setup(runner, runner_cfg);

    -- Wait for pipeline initialization (flush delay chain with default values)
    wait for 5 * C_CLK_PERIOD;
      if run("overlays characters") then
        info("Testing continuous pixel stream");

        i_data.avid <= '0';
        wait for 2 * C_CLK_PERIOD;

        -- Send continuous stream of pixels
        for i in 0 to 32 loop
          send_yuv444(
            100 + i*10, 200 + i*5, 250 - i*5,
            '1'
          );
        end loop;

        wait for 50 * C_CLK_PERIOD;
        info("Continuous stream test completed");

      end if;
    while test_suite loop

    end loop;

    test_done <= true;
    test_runner_cleanup(runner);
  end process;

  test_runner_watchdog(runner, 50 ms);

end architecture;
