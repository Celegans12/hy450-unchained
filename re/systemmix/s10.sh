strings -a -t x -n 2 ~/ota-work/tree/july/system/system/lib/libsystemmixservice.so | awk '{o=strtonum("0x"$1); if (o>=0x33d0 && o<0x3b90) print}'
