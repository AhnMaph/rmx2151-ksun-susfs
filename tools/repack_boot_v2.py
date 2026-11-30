#!/usr/bin/env python3
"""Swap the kernel in an Android boot image (header v2), keeping ramdisk, DTB, cmdline and AVB footer.

usage: repack_boot_v2.py BASE.img NEW_KERNEL OUT.img
       repack_boot_v2.py --selftest BASE.img   (rebuild BASE from its own parts; must match byte-for-byte)
"""
import hashlib
import struct
import sys

HDR_FMT = '<8s10I16s512s32s1024sIQIIQ'  # boot_img_hdr_v2 up to dtb_addr
HDR_SIZE = struct.calcsize(HDR_FMT)


def pad(n, ps):
    return (n + ps - 1) // ps * ps


def split(img):
    h = list(struct.unpack_from(HDR_FMT, img, 0))
    assert h[0] == b'ANDROID!', 'not an Android boot image'
    ks, ka, rs, ra, ss, sa, ta, ps, hv = h[1:10]
    assert hv == 2, f'header v{hv} not supported'
    rec_sz, dtb_sz = h[15], h[18]
    off = ps
    parts = {}
    for name, size in (('kernel', ks), ('ramdisk', rs), ('second', ss), ('recovery_dtbo', rec_sz), ('dtb', dtb_sz)):
        parts[name] = img[off:off + size]
        off += pad(size, ps)
    avb = None
    if img[-64:-60] == b'AVBf':
        # AVB footer: magic, major, minor, original_image_size, vbmeta_offset, vbmeta_size
        _, _, _, _, voff, vsz = struct.unpack('>4sIIQQQ', img[-64:-28])
        avb = (img[-64:], img[voff:voff + vsz])
    return h, parts, off, avb


def build(h, parts, total_len, avb):
    ps = h[8]
    h = list(h)
    h[1], h[3], h[5] = len(parts['kernel']), len(parts['ramdisk']), len(parts['second'])
    h[15], h[18] = len(parts['recovery_dtbo']), len(parts['dtb'])
    sha = hashlib.sha1()  # same id computation as AOSP mkbootimg for v2
    for name in ('kernel', 'ramdisk', 'second', 'recovery_dtbo', 'dtb'):
        sha.update(parts[name]); sha.update(struct.pack('<I', len(parts[name])))
    h[13] = sha.digest().ljust(32, b'\0')
    out = bytearray(struct.pack(HDR_FMT, *h).ljust(ps, b'\0'))
    for name in ('kernel', 'ramdisk', 'second', 'recovery_dtbo', 'dtb'):
        out += parts[name].ljust(pad(len(parts[name]), ps), b'\0')
    # Keep the original vbmeta blob right after the image and point the footer at it, as APatch's
    # repack does. Its hash descriptor goes stale; this unlocked bootloader does not enforce it.
    image_size = len(out)
    if avb:
        footer, vbmeta = avb
        out += vbmeta
        footer = bytearray(footer)
        struct.pack_into('>QQ', footer, 12, image_size, image_size)
    assert len(out) <= total_len - (64 if avb else 0), f'image {len(out)} too large for {total_len}'
    out = out.ljust(total_len, b'\0')
    if avb:
        out[-64:] = footer
    return bytes(out)


def main():
    if sys.argv[1] == '--selftest':
        base = open(sys.argv[2], 'rb').read()
        h, parts, used, avb = split(base)
        same = build(h, parts, len(base), avb) == base
        print(f'selftest: header ok, used={used} of {len(base)}, avb_footer={bool(avb)}, identical={same}')
        sys.exit(0 if same else 1)
    base = open(sys.argv[1], 'rb').read()
    h, parts, used, avb = split(base)
    parts['kernel'] = open(sys.argv[2], 'rb').read()
    out = build(h, parts, len(base), avb)
    open(sys.argv[3], 'wb').write(out)
    print(f'wrote {sys.argv[3]}: kernel {len(parts["kernel"])} B, ramdisk/dtb kept, avb_footer={bool(avb)}')


if __name__ == '__main__':
    main()
