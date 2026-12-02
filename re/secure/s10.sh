#!/bin/bash
cd <project>/re/secure
python3 -I or1k_range.py boot_package_scp_swapped.bin 9070 9130 | tee out_scp_ir_loop.txt
