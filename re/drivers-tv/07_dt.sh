#!/bin/bash
D=~/ota-work/dt/sunxi.dts
for pat in 'trix,' 'cedar' 'google-ve' 'dtmb' 'tvtop' 'decd\|tvd\b\|"allwinner,sunxi-tvd\|dec@' 'ge2d' 'tvutils\|tvfe\|tvcap\|tvdisp' 'mips' 'snd\|audio\|codec' 've@\|ve_' 'memremap' 'bufmem' 'hidtv'; do
  echo "== $pat"; grep -n "$pat" $D | head -25
done
