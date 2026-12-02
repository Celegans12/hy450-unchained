#!/bin/bash
# Show a public BSP file from the sparse clones: 33_show.sh <tree> <path> [from] [to]
sed -n "${3:-1},${4:-400}p" ~/tools/bsp/$1/$2
