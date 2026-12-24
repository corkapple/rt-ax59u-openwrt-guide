#!/usr/bin/env python3
"""Read-only inspection of an OpenWrt initramfs image for the ASUS RT-AX59U.

It never executes or modifies the file. It checks:
  * the U-Boot legacy image header (magic, header CRC, data CRC, size)
  * the OpenWrt FIT inside: kernel description, device tree, compression
  * optionally whether an official initramfs image is contained byte-for-byte

Usage:
  python3 -I inspect-trx.py FILE.trx [--official official-initramfs-kernel.bin]

What this CAN'T prove: that the compiled programs inside are untampered. A matching
CRC only shows the file is intact, not that it is trustworthy.
"""
import argparse
import datetime
import struct
import sys
import zlib

UIMAGE_MAGIC = 0x27051956
FDT_MAGIC = 0xD00DFEED


def parse_fdt(blob):
    """Return a list of (node_path, property_name, value_bytes)."""
    (magic, _total, off_struct, off_strings, _off_rsv, _ver, _lastcomp,
     _boot, size_strings, size_struct) = struct.unpack(">10I", blob[:40])
    if magic != FDT_MAGIC:
        raise ValueError("payload is not a flattened device tree / FIT image")
    st = blob[off_struct:off_struct + size_struct]
    strings = blob[off_strings:off_strings + size_strings]
    i, path, out = 0, [], []
    while i < len(st):
        tag = struct.unpack(">I", st[i:i + 4])[0]
        i += 4
        if tag == 1:  # begin node
            end = st.index(b"\0", i)
            name = st[i:end].decode(errors="replace")
            i += (end - i + 1 + 3) // 4 * 4
            path.append(name)
        elif tag == 2:  # end node
            path.pop()
        elif tag == 3:  # property
            length, name_off = struct.unpack(">II", st[i:i + 8])
            i += 8
            name = strings[name_off:strings.index(b"\0", name_off)].decode()
            out.append(("/".join(path), name, st[i:i + length]))
            i += (length + 3) // 4 * 4
        elif tag == 9:  # end
            break
    return out


def text(value):
    return value.rstrip(b"\0").decode(errors="replace")


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("file")
    ap.add_argument("--official", help="official initramfs-kernel.bin to compare against")
    args = ap.parse_args()

    data = open(args.file, "rb").read()
    print(f"File: {args.file}  ({len(data):,} bytes)")
    problems = 0

    if len(data) < 64 or struct.unpack(">I", data[:4])[0] != UIMAGE_MAGIC:
        print("FAIL  not a U-Boot legacy image (expected magic 27 05 19 56)")
        sys.exit(1)

    (_magic, hcrc, ts, size, load, entry, dcrc, os_, arch, typ, comp) = struct.unpack(
        ">IIIIIIIBBBB", data[:32])
    name = data[32:64].split(b"\0")[0].decode(errors="replace")
    header = bytearray(data[:64])
    header[4:8] = b"\0\0\0\0"
    print(f"      header: built {datetime.datetime.fromtimestamp(ts, datetime.timezone.utc):%Y-%m-%d %H:%M} UTC,"
          f" load 0x{load:x}, os={os_}, arch={arch}, type={typ}, comp={comp}, name={name!r}")

    for label, ok in (
        ("header CRC", (zlib.crc32(bytes(header)) & 0xFFFFFFFF) == hcrc),
        ("data CRC", (zlib.crc32(data[64:]) & 0xFFFFFFFF) == dcrc),
        ("size field matches file", size == len(data) - 64),
    ):
        print(("PASS  " if ok else "FAIL  ") + label)
        problems += 0 if ok else 1

    payload = data[64:]
    try:
        props = parse_fdt(payload)
    except (ValueError, IndexError, struct.error) as e:  # truncated or malformed
        print(f"FAIL  {e}")
        sys.exit(1)

    print("\nFIT contents:")
    nodes = {}
    for path, pname, value in props:
        if pname == "description" and len(value) < 120:
            print(f"  {path or '/':<28} {text(value)}")
        if pname == "data":
            nodes[path] = value
        if pname in ("compression", "type", "arch") and len(value) < 32 and path.startswith("/images"):
            print(f"  {path:<28} {pname} = {text(value)}")
    for path, value in nodes.items():
        print(f"  {path:<28} data {len(value):,} bytes")

    has_initrd = any("initrd" in p for p in nodes)
    print("\nNotes:")
    print("  - separate initrd node:", "yes (like an official build)" if has_initrd
          else "NO (root filesystem is built into the kernel: a custom build)")

    if args.official:
        official = open(args.official, "rb").read()
        print("  - official image embedded byte-for-byte:", "yes" if official in data else "NO")
        print("  - payload identical to official:", "yes" if payload == official else "NO")

    print("\nReminder: CRCs prove the file is intact, not that it is trustworthy.")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
