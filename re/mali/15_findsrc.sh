#!/bin/bash
find ~ <project> -maxdepth 7 \( -name "mali_kbase_ioctl.h" -o -name "mali_kbase_core_linux.c" -o -name "mali_base_jm_kernel.h" \) 2>/dev/null | head
