import struct, sys
def ck(b):
    b=bytearray(b); stored=struct.unpack_from('<I',b,12)[0]
    struct.pack_into('<I',b,12,0x5F0A6C39)
    s=sum(struct.unpack('<%dI'%(len(b)//4),b))&0xffffffff
    return stored,s
for fn in sys.argv[1:]:
    b=open(fn,'rb').read()
    jmp,magic,cs,length,phs=struct.unpack_from('<I8sIII',b,0)
    print('==',fn,len(b))
    print(' jump %08x magic %s checksum %08x length %d pub_head_size %d'%(jmp,magic,cs,length,phs))
    print(' pub_head_vsn %r ret_addr %08x run_addr %08x boot_cpu %08x platform %r'%(b[0x18:0x1c],*struct.unpack_from('<III',b,0x1c),b[0x28:0x30]))
    st,calc=ck(b[:length]); print(' checksum stored %08x calc(sum32 with stamp 0x5F0A6C39) %08x %s'%(st,calc,'OK' if st==calc else 'BAD'))
    o=0x30
    prvt_size=struct.unpack_from('<I',b,o)[0]; print(' prvt_head_size %d vsn %r'%(prvt_size,b[o+4:o+8]))
    dram=struct.unpack_from('<32I',b,o+8); print(' dram_para[32]:',' '.join('%x'%x for x in dram))
    p=o+8+128
    uart_port=struct.unpack_from('<i',b,p)[0]; print(' uart_port',uart_port)
    # normal_gpio_cfg = 8 bytes: port,port_num,mul_sel,pull,drv_level,data_level,reserved[2]
    def g(off,n):
        out=[]
        for i in range(n):
            port,num,mul,pull,drv,dat=b[off+8*i:off+8*i+6]
            if port: out.append('P%s%d mux%d pull%d drv%d dat%d'%(chr(ord('A')+port-1),num,mul,pull,drv,dat))
        return out
    print(' uart_ctrl', g(p+4,2))
    jt=struct.unpack_from('<i',b,p+20)[0]; print(' enable_jtag',jt, g(p+24,5))
    print(' storage_gpio', g(p+64,32))
    sd=p+64+256
    print(' storage_data @%#x:'%sd, b[sd:sd+64].hex())
    import re
    print(' strings:', [s.decode() for s in re.findall(rb'[ -~]{6,}',b)][:80])
