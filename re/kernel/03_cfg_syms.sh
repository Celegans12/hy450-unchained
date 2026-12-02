O=~/ota-work/kre; V=~/ota-work/apctv/vmx/vmlinux
cd $O
python3 - <<'PY'
import gzip
b=open('~/ota-work/apctv/kernel/Image','rb').read()
i=b.find(b'IKCFG_ST'); j=b.find(b'IKCFG_ED',i)
open('~/ota-work/kre/july.config','wb').write(gzip.decompress(b[i+8:j]))
import re; print(re.search(rb'Linux version [ -~]+',b).group(0))
PY
wc -l july.config
arm-linux-gnueabi-nm -n $V > nm.txt; wc -l nm.txt
readelf -S $V | head -60 > sections.txt
diff <(grep -v '^#' ~/ota-work/kernel-old/kernel.config | sort) <(grep -v '^#' july.config|sort) > cfgdiff.txt; wc -l cfgdiff.txt
cp july.config nm.txt cfgdiff.txt <project>/re/kernel/
