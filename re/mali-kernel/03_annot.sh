#!/bin/bash
cd ~/ota-work/vendorlibs/lib/modules
O=<project>/re/mali-kernel
python3 $O/annot.py mali_kbase.ko $O/02_glue_dis.txt > $O/03_glue_annot.txt
grep -c '; ' $O/03_glue_annot.txt
