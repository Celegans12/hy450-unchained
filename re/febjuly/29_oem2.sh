I=<project>/backup/partitions/media_data.img
MTOOLS_SKIP_CHECK=1 mdir -/ -i $I :: 2>&1 | grep -v '^$' | head -60
