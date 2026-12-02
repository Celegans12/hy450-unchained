#!/bin/bash
# Outline a public BSP file: 53_soc_outline.sh <tree> <path>
f=~/tools/bsp/$1/$2
wc -l $f
grep -nE '^[a-z].*\(|^static|^EXPORT|^module|^MODULE|SENSOR_DEVICE_ATTR|DEVICE_ATTR|mutex|^#define|^struct|^enum' $f
