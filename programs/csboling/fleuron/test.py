#!/usr/bin/env python3
"""
fleuron - unit tests
based on videomancer-sdk/tests/vhdl/run.py
"""

import sys
from pathlib import Path
from vunit import VUnit

vu = VUnit.from_argv(compile_builtins=False)
vu.add_vhdl_builtins()

project_root = Path(__file__).parent
fpga_dir = project_root.parent.parent.parent / "videomancer-sdk" / "fpga"
test_dir = Path(__file__).parent

rtl_lib = vu.add_library('rtl_lib')

# Add common video packages (in dependency order)
video_stream_dir = fpga_dir / "common" / "rtl" / "video_stream"
video_timing_dir = fpga_dir / "common" / "rtl" / "video_timing"
video_sync_dir = fpga_dir / "common" / "rtl" / "video_sync"

# Add packages first
rtl_lib.add_source_files(video_stream_dir / "video_stream_pkg.vhd")
rtl_lib.add_source_files(video_timing_dir / "video_timing_pkg.vhd")
rtl_lib.add_source_files(video_sync_dir / "video_sync_pkg.vhd")

# Add core package files (using yuv444_30b as default for testing)
core_rtl_dir = fpga_dir / "core" / "yuv444_30b" / "rtl"
rtl_lib.add_source_files(core_rtl_dir / "core_pkg.vhd")
rtl_lib.add_source_files(core_rtl_dir / "program_top.vhd")

# Add utility modules
utils_dir = fpga_dir / "common" / "rtl" / "utils"
rtl_lib.add_source_files(utils_dir / "sync_slv.vhd")
rtl_lib.add_source_files(project_root / "font_bram.vhd")

# Add files for this project
rtl_lib.add_source_files(project_root / "fleuron.vhd")
test_lib = vu.add_library("test_lib")
test_lib.add_source_files(test_dir / "tb_*.vhd")


if __name__ == "__main__":
    try:
        vu.main()
    except SystemExit as e:
        sys.exit(e.code)


