#!/bin/bash
# aic_userconfig.txt: line-ending vs content change.
J=~/ota-work/tree/july/vendor/etc/firmware/aic_userconfig.txt; S=~/fwdl/h713_20250922_gd/work/tree/vendor_a/etc/firmware/aic_userconfig.txt
file $J $S; diff <(tr -d '\r' < $J) <(tr -d '\r' < $S) && echo "content identical after CR strip"
