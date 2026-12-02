#!/bin/bash
S=~/build/h713/kbase-r47p0/src
python3 -I <project>/re/newos/108_hunkmatch.py $S/kernel $S/cve_patches/*.diff
