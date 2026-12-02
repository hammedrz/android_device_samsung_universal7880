#!/usr/bin/env python3
#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

"""Add the Samsung DTBH device-tree image to a version 0 boot image.

The Exynos bootloader reads the DT size from the header version field and the
DT itself from the page after the second-stage image, and warns unless the
image ends with SEANDROIDENFORCE. LineageOS 22.2 produced this with its own
mkbootimg --dt; LineageOS 24 uses AOSP mkbootimg, so the DT is added here,
with the same layout and image ID.

Usage: mkbootimg_dt.py <boot or recovery image> <dt.img>   (edits the image)
"""

import hashlib
import struct
import sys

HEADER_VERSION_OFFSET = 40
ID_OFFSET = 576
SIGNATURE = b'SEANDROIDENFORCE'


def main(image_path, dt_path):
    with open(image_path, 'rb') as f:
        image = bytearray(f.read())
    with open(dt_path, 'rb') as f:
        dt = f.read()

    if image[:8] != b'ANDROID!':
        sys.exit(f'{image_path}: not an Android boot image')
    (kernel_size, _, ramdisk_size, _, second_size, _, _, page_size,
     header_version) = struct.unpack_from('<9I', image, 8)
    if header_version != 0:
        sys.exit(f'{image_path}: header version {header_version}; '
                 'the DT size needs the version 0 header field')

    def padded(size):
        return -(-size // page_size) * page_size

    # Image ID as mkbootimg --dt computed it: each part, then its size.
    sha = hashlib.sha1()
    end = page_size
    for size in (kernel_size, ramdisk_size, second_size):
        sha.update(image[end:end + size])
        sha.update(struct.pack('<I', size))
        end += padded(size)
    sha.update(dt)
    sha.update(struct.pack('<I', len(dt)))
    if len(image) != end:
        sys.exit(f'{image_path}: {len(image) - end} unexpected bytes after '
                 'the second-stage image')

    struct.pack_into('<I', image, HEADER_VERSION_OFFSET, len(dt))
    struct.pack_into('32s', image, ID_OFFSET, sha.digest())
    image += dt.ljust(padded(len(dt)), b'\0') + SIGNATURE

    with open(image_path, 'wb') as f:
        f.write(image)


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit(__doc__.strip().splitlines()[-1])
    main(*sys.argv[1:])
