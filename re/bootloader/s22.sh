cd <project>/re/bootloader
P=<project>/backup/partitions
python3 -I envtool.py dump $P/env_a.img | head -3
python3 -I envtool.py dump work/fw/env.fex | head -1
# round-trip test: rebuild without changes must be byte-identical
python3 -I envtool.py set $P/env_a.img /tmp/env_rt.img >/dev/null && cmp /tmp/env_rt.img $P/env_a.img && echo ROUNDTRIP_IDENTICAL_env_a
python3 -I envtool.py set work/fw/env.fex /tmp/env_rt2.img >/dev/null && cmp /tmp/env_rt2.img work/fw/env.fex && echo ROUNDTRIP_IDENTICAL_env_fex
