#!/bin/bash
R=~/fwdl/repos/allwinner-h713-linux
cd $R
ls docs/subsystems docs/guides docs/usage
wc -c docs/subsystems/* | sort -n | tail -40
