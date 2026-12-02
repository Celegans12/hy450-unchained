cd <project>/re/bootloader
P=<project>/backup/partitions
python3 -I envcrc.py work/fw/env.fex $P/env_a.img $P/env_b.img | tee out_envcrc.txt
python3 -I - <<'P'
b=open('<project>/re/bootloader/work/fw/env.fex','rb').read()
d=b[4:].split(b'\0\0')[0].split(b'\0')
open('<project>/re/bootloader/out_env_fex.txt','w').write('\n'.join(x.decode('latin1') for x in d)+'\n')
b=open('<project>/backup/partitions/env_a.img','rb').read()
d=b[4:].split(b'\0\0')[0].split(b'\0')
open('<project>/re/bootloader/out_env_a.txt','w').write('\n'.join(x.decode('latin1') for x in d)+'\n')
P
cat out_env_fex.txt; echo ======; diff out_env_fex.txt out_env_a.txt
grep -n "env\|ENV" work/fw/sys_partition.fex | head; ls -la $P/env_a.img
