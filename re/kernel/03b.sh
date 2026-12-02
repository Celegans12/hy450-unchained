O=~/ota-work/kre; cd $O
python3 - <<'PY'
import gzip,re
for f in ['~/ota-work/apctv/kernel/kernel.zImage','~/ota-work/apctv/vmx/vmlinux']:
  b=open(f,'rb').read()
  i=b.find(b'IKCFG_ST'); j=b.find(b'IKCFG_ED',i)
  print(f,i,j)
  if i>0:
    open('~/ota-work/kre/july.config','wb').write(gzip.decompress(b[i+8:j])); 
    m=re.search(rb'Linux version [ -~]+',b); print(m.group(0)); break
PY
wc -l july.config
diff <(grep -v '^#' ~/ota-work/kernel-old/kernel.config | sort) <(grep -v '^#' july.config|sort) > cfgdiff.txt; wc -l cfgdiff.txt; cat cfgdiff.txt | head -40
cp july.config nm.txt cfgdiff.txt <project>/re/kernel/
