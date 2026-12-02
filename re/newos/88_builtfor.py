"""Find code that references the 'The DDK (built for 0x%x ...' message and print the instructions before it,
to read the product ID the blob was built for.  usage: python -I 88_builtfor.py blob.so blob.dis"""
import re, sys, struct
so, dis = sys.argv[1], sys.argv[2]
data = open(so, 'rb').read()
off = data.find(b'The DDK (built for 0x%x')
# ELF64 program headers: map file offset -> vaddr via PT_LOAD
phoff, = struct.unpack_from('<Q', data, 0x20); phnum, = struct.unpack_from('<H', data, 0x38)
va = None
for i in range(phnum):
    p = phoff + i * 56
    t, fl, o, v, pa, fs, ms, al = struct.unpack_from('<IIQQQQQQ', data, p)
    if t == 1 and o <= off < o + fs: va = v + (off - o)
start = data.rfind(b'\0', 0, off) + 1          # string may start earlier ("ERROR: ...")
va_s = va - (off - start)
print(so.split('/')[-1], 'string va %#x (msg start %#x)' % (va, va_s))
page, lo = va_s & ~0xfff, va_s & 0xfff
lines = open(dis, errors='replace').read().splitlines()
for i, l in enumerate(lines):
    if re.search(r'adrp\s+x\d+, 0x%x\b' % page, l):
        for j in range(i, min(i + 8, len(lines))):
            if re.search(r'add\s+x\d+, x\d+, #0x%x\b' % lo, lines[j]):
                print('--- ref at', lines[i].split(':')[0].strip())
                for k in range(max(0, i - 30), min(len(lines), j + 4)): print('   ', lines[k][:105])
                break
