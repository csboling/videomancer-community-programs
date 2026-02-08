#!/usr/bin/env python3
'''fleuron - build hook

downloads a pixel font file (binary file consisting of 8 bit by 8 bit
characters each packed into 8 bytes) and uses it to generate a .vhd
file that instantiates a 4K BRAM initialized with the contents of the
pixel font

'''

pixelfont_url = 'https://github.com/agg23/8-bit-fonts/raw/refs/heads/master/output.pf'
pixelfont_filename = 'pixelfont.pf'

from binascii import hexlify
import os
from pathlib import Path
from urllib.request import urlretrieve

def get_pixelfont(url, fname):
    if not Path(fname).is_file():
        print(f'pixel font file "{fname}" does not yet exist, downloading from {url}')
        urlretrieve(url, fname)
    with open(fname, 'rb') as f:
        print(f'reading pixel font file {fname}')
        return f.read()

if __name__ == '__main__':
    script_dir = os.path.dirname(os.path.realpath(__file__))
    pf = get_pixelfont(pixelfont_url, os.path.join(script_dir, pixelfont_filename))
    print('download OK. generating BRAM definition')

    vhd_fname = os.path.join(script_dir, 'font_bram.vhd')
    with open(vhd_fname, 'w') as f:
        f.write('''library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity font_bram is
  generic (
    READ_MODE  : integer := 1;
    WRITE_MODE : integer := 0
  );
  port (
    RDATA : out std_logic_vector(2 ** (4 - READ_MODE) - 1 downto 0);
    RADDR : in std_logic_vector(8 + READ_MODE - 1 downto 0);
    RE    : in std_logic;
    RCLK  : in std_logic;
    RCLKE : in std_logic;
    WDATA : in std_logic_vector(2 ** (4 - WRITE_MODE) - 1 downto 0);
    WADDR : in std_logic_vector(8 + READ_MODE - 1 downto 0);
    WE    : in std_logic;
    WCLK  : in std_logic;
    WCLKE : in std_logic
  );
end entity font_bram;

architecture rtl of font_bram is
  component SB_RAM40_4K is
    generic (
      READ_MODE  : integer := 0;
      WRITE_MODE : integer := 0;
      INIT_0     : string;
      INIT_1     : string;
      INIT_2     : string;
      INIT_3     : string;
      INIT_4     : string;
      INIT_5     : string;
      INIT_6     : string;
      INIT_7     : string;
      INIT_8     : string;
      INIT_9     : string;
      INIT_A     : string;
      INIT_B     : string;
      INIT_C     : string;
      INIT_D     : string;
      INIT_E     : string;
      INIT_F     : string
    );
    port (
      RDATA : out std_logic_vector(2 ** (4 - READ_MODE) - 1 downto 0);
      RADDR : in std_logic_vector(8 + READ_MODE - 1 downto 0);
      RE    : in std_logic;
      RCLK  : in std_logic;
      RCLKE : in std_logic;
      WDATA : in std_logic_vector(2 ** (4 - WRITE_MODE) - 1 downto 0);
      WADDR : in std_logic_vector(8 + READ_MODE - 1 downto 0);
      WE    : in std_logic;
      WCLK  : in std_logic;
      WCLKE : in std_logic
    );
  end component SB_RAM40_4K;
begin
  bram : SB_RAM40_4K
    generic map (
      READ_MODE  => READ_MODE,
      WRITE_MODE => WRITE_MODE,
''')
        for i in range(0, 16):
            chunk = pf[i * 32 : i * 32 + 32]
            if len(chunk) == 0:
                break
            hex_chunk = hexlify(chunk).decode()
            if i != 0:
                f.write(',\n')
            f.write(f'      INIT_{i:X} => X"{hex_chunk}"')
        f.write('''
    )
    port map (
      RDATA => RDATA,
      RADDR => RADDR,
      RE => RE,
      RCLK => RCLK,
      RCLKE => RCLKE,
      WDATA => WDATA,
      WADDR => WADDR,
      WE => WE,
      WCLK => WCLK,
      WCLKE => WCLKE
    );
end architecture rtl;
''')

    print(f'generated {vhd_fname}')
