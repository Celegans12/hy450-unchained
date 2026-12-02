"""Build a minimal custom.zip for Allwinner's CustomInstallRunnerAction: only env.fex (our own
current env, byte-identical to what the payload writes to env_b). No boot0 / u-boot / toc files,
so nothing is burned to the eMMC boot area. Padded to a 4 KiB multiple for the payload."""
import sys, zipfile, io
env = open('<project>/backup/partitions/env_a.img', 'rb').read()
def build(comment_len):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w', compression=zipfile.ZIP_STORED) as z:
        z.writestr('env.fex', env)
        z.comment = b'\0' * comment_len
    return buf.getvalue()
# Pad to a 4 KiB multiple *inside the zip comment* (like the vendor's custom.zip), because
# libziparchive rejects files with bytes after the end-of-central-directory record.
base = len(build(0))
data = build(-base % 4096)
assert len(data) % 4096 == 0
import struct
eocd = data.rfind(b'PK\x05\x06')
assert eocd + 22 + struct.unpack_from('<H', data, eocd + 20)[0] == len(data), 'EOCD must end exactly at EOF'
open(sys.argv[1], 'wb').write(data)
print('custom.zip', len(data), 'bytes; entries:', zipfile.ZipFile(io.BytesIO(data)).namelist())
