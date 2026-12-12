#!/bin/bash
# Fresh copy of cedrus-0924 (0922+0923+0925) -> afbc-direct/cedrus, apply 02_cedrus_edit.py, build the module.
set -e
. <project>/re/afbc/direct/env.sh
cd $W
rm -rf cedrus cedrus-base
rsync -a --exclude='*.o' --exclude='*.ko' --exclude='.*.cmd' --exclude='*.mod' --exclude='*.mod.c' \
  --exclude=modules.order --exclude=Module.symvers --exclude='*.orig' ../vefreq-test/cedrus-0924/ cedrus-base/
cp -a cedrus-base cedrus
python3 $R/02_cedrus_edit.py $W/cedrus
podman exec h713-build bash -c "make -C /work/mainline/build/$(basename $K) ARCH=arm64 LLVM=1 M=/work/afbc-direct/cedrus modules" 2>&1 | tail -20
