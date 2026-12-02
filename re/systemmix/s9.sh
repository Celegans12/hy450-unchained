cd ~/ota-work/tree/july/system/system
O=<project>/re/systemmix
sed -n '/^00006190/,/^000061c0/p' $O/libsystemmixservice.dis.ann
llvm-readelf-21 -r -W lib/libsystemmixservice.so > $O/libsystemmixservice.relocs.full 2>&1
grep -c . $O/libsystemmixservice.relocs.full
awk '{o=strtonum("0x"$1); if (o>=0x8a5c && o<0x8b3c) print}' $O/libsystemmixservice.relocs.full | llvm-cxxfilt-21
echo == BpVtable
awk '{o=strtonum("0x"$1); if (o>=0x87b4 && o<0x885c) print}' $O/libsystemmixservice.relocs.full | llvm-cxxfilt-21
echo == relative entries at vtable
python3 - <<'EOF'
import subprocess,struct
f=open('lib/libsystemmixservice.so','rb').read()
# .data.rel.ro vaddr 0x8300 off 0x6300
for va in range(0x8a5c,0x8ab0,4):
    print(hex(va), hex(struct.unpack_from('<I',f,va-0x2000)[0]))
EOF
