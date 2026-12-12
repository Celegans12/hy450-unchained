#!/bin/bash
# Generate kernel patch bodies (0940 cedrus, 0941 afbd) as diffs against the copied bases.
. <project>/re/afbc/direct/env.sh
cd $W
(cd cedrus-base && for f in *.c *.h Makefile; do :; done)
diff -urN --exclude='*.o' --exclude='*.ko' --exclude='.*' --exclude='*.mod*' --exclude=modules.order --exclude=Module.symvers \
  cedrus-base cedrus | sed -e 's#^--- cedrus-base/#--- a/drivers/staging/media/sunxi/cedrus/#' -e 's#^+++ cedrus/#+++ b/drivers/staging/media/sunxi/cedrus/#' \
  -e 's#^diff -urN.*##' > $R/0940.body
diff -u afbd-base/sun50i-h713-afbd.c afbd/sun50i-h713-afbd.c | sed -e 's#^--- afbd-base/#--- a/drivers/gpu/drm/tiny/#' -e 's#^+++ afbd/#+++ b/drivers/gpu/drm/tiny/#' > $R/0941.body
wc -l $R/0940.body $R/0941.body
