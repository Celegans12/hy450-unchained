#!/bin/bash
BP=~/ota-work/re-display/bp/boot_package.fex
strings -n 5 $BP | grep -iE 'display\.bin|mips|LogoReg|LogRegData|bootlogo|tse|panel_config|Reserve0|keystone|prj' | sort -u | head -40
strings -n 5 $BP | grep -E '^[0-9]+\.[0-9]+\.[0-9]+' | head; strings -n 5 $BP | grep -iE 'optee.*[0-9]\.[0-9]|3\.[0-9]+\.0|2\.[0-9]\.0' | head
