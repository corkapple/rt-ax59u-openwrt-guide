#!/usr/bin/env python3
"""Read the non-secret Wi-Fi/LAN settings out of an ASUS 'HDR2' settings backup.

ASUS routers save settings in an obfuscated format that OpenWrt can't import. This
script decodes it locally and prints ONLY a whitelist of non-secret keys, plus a
note on whether Wi-Fi passwords exist and how long they are. It never prints a
password, key or token.

Usage: python3 -I decode-asus-cfg.py Settings_RT-AX59U.CFG
"""
import re
import sys

SAFE_KEYS = [
    # main networks (wl0 = 2.4 GHz, wl1 = 5 GHz on the RT-AX59U)
    "wl0_ssid", "wl1_ssid", "smart_connect_x",
    "wl0_auth_mode_x", "wl1_auth_mode_x", "wl0_crypto", "wl1_crypto",
    "wl0_country_code", "wl1_country_code", "wl0_channel", "wl1_channel",
    "wl0_radio", "wl1_radio", "wl0_closed", "wl1_closed",
    # guest networks (wl0.1 / wl1.1)
    "wl0.1_ssid", "wl0.1_bss_enabled", "wl0.1_auth_mode_x", "wl0.1_ap_isolate",
    "wl0.1_lanaccess", "wl0.1_closed",
    "wl1.1_ssid", "wl1.1_bss_enabled", "wl1.1_auth_mode_x",
    # LAN / WAN / time
    "lan_ipaddr", "lan_netmask", "dhcp_start", "dhcp_end", "wan0_proto", "time_zone",
]
SECRET_KEYS = ["wl0_wpa_psk", "wl1_wpa_psk", "wl0.1_wpa_psk", "wl1.1_wpa_psk"]


def decode(path):
    data = open(path, "rb").read()
    if data[:4] != b"HDR2":
        sys.exit("This doesn't look like an ASUS HDR2 settings file (expected 'HDR2' header).")
    rand = data[7]
    # Each byte c (< 0xFD) decodes to 0xFF + rand - c; bytes >= 0xFD are separators.
    return bytes(0 if c >= 0xFD else (0xFF + rand - c) & 0xFF for c in data[8:])


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    pairs = dict(re.findall(rb"([a-z0-9_.]+)=([ -~]*)", decode(sys.argv[1])))
    print(f"Decoded {len(pairs)} settings. Non-secret values:\n")
    for key in SAFE_KEYS:
        value = pairs.get(key.encode())
        if value is not None:
            print(f"  {key:<22} = {value.decode()}")
    print("\nPasswords (values hidden):")
    for key in SECRET_KEYS:
        value = pairs.get(key.encode())
        if value is None:
            continue
        state = f"present, {len(value)} characters" if value else "empty"
        print(f"  {key:<22} {state}")
    print("\nNote: country 'EU' isn't valid in OpenWrt; use a real two-letter code.")


if __name__ == "__main__":
    main()
