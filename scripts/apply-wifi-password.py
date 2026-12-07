#!/usr/bin/env python3
"""Copy Wi-Fi password(s) from an ASUS settings backup to an OpenWrt router, unseen.

RUN THIS YOURSELF in your own terminal. Do not ask an AI assistant to run it: the
point is that nobody else sees the password. It reads the password from the backup
and sends it to the router over SSH standard input. It is never printed, logged or
placed on a command line (so it won't show in `ps`).

  --target main   sets the key on default_radio0 (2.4 GHz) and default_radio1 (5 GHz)
                  from the backup's wl0_wpa_psk and wl1_wpa_psk, then enables both
  --target guest  sets the key on guest_radio0 from wl0.1_wpa_psk, then enables it
                  (create it first with guest-network.sh)

Usage:
  python3 -I apply-wifi-password.py --cfg Settings.CFG --host root@192.168.1.1 \
      --identity ~/router_ai_key --target main
"""
import argparse
import re
import subprocess
import sys


def decode(path):
    data = open(path, "rb").read()
    if data[:4] != b"HDR2":
        sys.exit("Not an ASUS HDR2 settings file.")
    rand = data[7]
    return bytes(0 if c >= 0xFD else (0xFF + rand - c) & 0xFF for c in data[8:])


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--cfg", required=True, help="ASUS settings backup (.CFG)")
    ap.add_argument("--host", required=True, help="e.g. root@192.168.1.1")
    ap.add_argument("--identity", help="SSH private key file")
    ap.add_argument("--port", default="22")
    ap.add_argument("--target", choices=["main", "guest"], required=True)
    args = ap.parse_args()

    kv = dict(re.findall(rb"([a-z0-9_.]+)=([ -~]*)", decode(args.cfg)))

    if args.target == "main":
        secrets = [kv.get(b"wl0_wpa_psk", b""), kv.get(b"wl1_wpa_psk", b"")]
        remote = (
            "IFS= read -r p2; IFS= read -r p5; "
            'uci set wireless.default_radio0.key="$p2"; '
            'uci set wireless.default_radio1.key="$p5"; '
            "uci set wireless.default_radio0.disabled=0; "
            "uci set wireless.default_radio1.disabled=0; "
            "uci commit wireless; wifi reload; echo done"
        )
    else:
        secrets = [kv.get(b"wl0.1_wpa_psk", b"")]
        remote = (
            "IFS= read -r p; "
            'uci set wireless.guest_radio0.key="$p"; '
            "uci set wireless.guest_radio0.disabled=0; "
            "uci commit wireless; wifi reload; echo done"
        )

    for secret in secrets:
        if not 8 <= len(secret) <= 63:
            sys.exit("No usable password found in the backup; nothing was changed.")

    cmd = ["ssh", "-p", args.port, "-o", "BatchMode=yes"]
    if args.identity:
        cmd += ["-i", args.identity, "-o", "IdentitiesOnly=yes"]
    cmd += [args.host, remote]

    result = subprocess.run(cmd, input=b"\n".join(secrets) + b"\n", capture_output=True)
    if result.returncode:
        print((result.stdout + result.stderr).decode(errors="replace").strip())
        sys.exit(result.returncode)
    print("Password set and network enabled.")


if __name__ == "__main__":
    main()
