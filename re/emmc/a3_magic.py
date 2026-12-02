import re
IMG='<project>/backup/emmc-head-2713MiB.img'
END=0x2400000
d=open(IMG,'rb').read(END)
mags={b'eGON.BT0':'boot0',b'sunxi-package':'pkg',b'\xd0\x0d\xfe\xed':'fdt',b'ANDROID!':'abootimg',b'VNDRBOOT':'vendorboot',b'AVB0':'vbmeta',b'EFI PART':'gpt',
 b'softw411':'sunxi_mbr',b'DLINFO':'dlinfo',b'TOC0.GLH':'toc0',b'sunxi-secure':'toc1',b'bootpara':'bootparam',b'sdmmc_arg':'sdmmc_arg',
 bytes.fromhex('48392517'):'secstore_item',b'\x1f\x8b\x08':'gzip',b'hsqs':'squashfs',b'BCAB':'misc_bcab',b'uboot':'uboot_hdr',b'MIE;':'pkg_end',b'TSE':'tse',
 b'\x53\xef':'(ext magic, only checked at +0x438)'}
for m,n in mags.items():
    if n.startswith('(ext'): continue
    hits=[h.start() for h in re.finditer(re.escape(m),d)]
    if n in ('gzip','tse','uboot_hdr','secstore_item') : hits=[h for h in hits if h%16==0 or n=='secstore_item']
    print(f'{n:14s} {len(hits):4d} ', ' '.join(hex(x) for x in hits[:24]))
# printable strings >=12 outside known code regions
known=[(0x2000,0xa000),(0x20000,0x28000),(0xC00000,0xD2C400),(0x1004000,0x1130400)]
out=[]
for mm in re.finditer(rb'[ -~]{10,}',d):
    o=mm.start()
    if any(a<=o<b for a,b in known): continue
    out.append((o,mm.group()[:60]))
print('strings outside boot0/pkg:',len(out))
for o,s in out[:40]: print(' ',hex(o),s)
