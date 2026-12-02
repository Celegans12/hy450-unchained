#!/bin/bash
W=~/build/h713/.ukv; P=<project>/re/newos/88_builtfor.py
for f in rk-g15p0 rk-g29p1; do python3 -I $P $W/$f.so $W/$f.dis | head -45; done
