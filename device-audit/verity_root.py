"""Compute dm-verity root of first N blocks of an image. usage: verity_root.py img nblocks salt_hex alg"""
import sys, hashlib
BS = 4096
img, n, salt, alg = sys.argv[1], int(sys.argv[2]), bytes.fromhex(sys.argv[3]), sys.argv[4]
data = open(img, 'rb').read(n * BS)
level = [hashlib.new(alg, salt + data[i:i+BS]).digest() for i in range(0, len(data), BS)]
while True:
    # each hash padded to a power of two? AVB: digest_padding = next pow2 of digest size
    ds = len(level[0]); pad = 1
    while pad < ds: pad <<= 1
    blob = b''.join(h + b'\0' * (pad - ds) for h in level)
    blob = blob.ljust(-(-len(blob) // BS) * BS, b'\0')
    if len(blob) == BS:
        print(hashlib.new(alg, salt + blob).hexdigest()); break
    level = [hashlib.new(alg, salt + blob[i:i+BS]).digest() for i in range(0, len(blob), BS)]
