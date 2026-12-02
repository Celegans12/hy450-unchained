#!/bin/bash
# Prep several files and print sizes.
for f in "$@"; do bash <project>/re/vendor-drivers/29_prep.sh $f | head -1; done
