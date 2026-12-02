#!/bin/bash
# What does the mainline H713 project say about booting/installing from a USB stick vs FEL cable?
R=~/fwdl/repos/allwinner-h713-linux
grep -n -iE "usb stick|usb-stick|stick|usb drive|a-to-a|a to a|male|FEL|efex|installer" $R/FLASHING.md $R/README.md $R/docs/usage/*.md 2>/dev/null | cut -c1-260 | head -60
ls $R/installer $R/docs/usage 2>/dev/null
