# ASUS RT-AX59U OpenWrt guide: install, ad blocking, encrypted DNS and hardening

[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
![OpenWrt 25.12](https://img.shields.io/badge/OpenWrt-25.12.6-blue)
![ASUS RT-AX59U](https://img.shields.io/badge/router-ASUS%20RT--AX59U-lightgrey)


A step-by-step guide for replacing the stock firmware on an **ASUS RT-AX59U** with
the open-source **OpenWrt**, then adding network-wide ad/malware blocking,
encrypted DNS, an isolated guest network for smart-home gadgets, and a hardened
firewall.

It was written from a real, successful upgrade (OpenWrt 25.12.6, December 2026),
done together with an AI assistant. **It is easiest to follow with an AI helping**
(see [AI-GUIDE.md](AI-GUIDE.md)) — but every step is also written out so you can do
it by hand.

> ⚠️ **Flashing a router can brick it.** Read [docs/01-before-you-start.md](docs/01-before-you-start.md)
> first. Do not do this on your only internet connection unless you accept the risk.
> You do everything here at your own risk; nothing in this repo is a guarantee.

## Is this for you?

- **Only for the RT-AX59U.** Other routers (even sister models like the RT-AX52 or
  RT-AX57M) use different images and procedures. Do not reuse the files here on them.
- You are comfortable running a few commands in a terminal and using a web page.
- You can connect the router to your computer with an **Ethernet cable**.

## What you end up with

| Area | Result |
|---|---|
| Firmware | Official OpenWrt, no leftover unofficial build |
| Ads / trackers / malware | ~447,000 domains blocked for every device, plus a way for you to allow/block more |
| DNS privacy | Lookups leave the router encrypted (DNS over HTTPS) to resolvers that also block known-malicious domains |
| Bypass protection | Devices using their own DNS are redirected to the router; DNS-over-TLS is blocked |
| Guest / IoT Wi-Fi | Separate network that can reach the internet only (your vacuum, TV, etc. can't see your computers) |
| Firewall | Nothing reachable from the internet, invalid packets dropped, WAN pings off, admin pages LAN-only with HTTPS |
| Speed | Hardware flow offloading for full gigabit routing |

## The honest part: how OpenWrt gets onto this router

The stock ASUS web page refuses OpenWrt's official first-install image. The OpenWrt
wiki's documented route is a community-built `.trx` file (an *unofficial* image
hosted on a personal Google Drive). It is only a temporary stepping stone: you flash
the **official** OpenWrt image straight afterwards, which erases it.

This guide does not hide that. It shows you how to **inspect the file before you
use it** ([`scripts/inspect-trx.py`](scripts/inspect-trx.py)) and tells you what the
inspection can and can't prove. If you are not comfortable with that, stay on stock
ASUS firmware — that is a perfectly reasonable choice.

## The path

1. [Before you start](docs/01-before-you-start.md) — requirements, risks, backups
2. [Install OpenWrt](docs/02-install-openwrt.md) — the two-step flash
3. [Restore your Wi-Fi](docs/03-restore-wifi.md) — reuse your old name and password
4. [Ad blocking and hardening](docs/04-hardening.md) — one script, explained
5. [Guest / smart-home network](docs/05-guest-network.md)
6. [Verify and maintain](docs/06-verify-and-maintain.md) — prove it works, keep it safe

## Repo layout

```
README.md            this page
AI-GUIDE.md          how to use an AI assistant for this (and safely)
docs/                the step-by-step guides
scripts/             small helper scripts (all read before you run them!)
  backup-partitions.sh   save bootloader + Wi-Fi calibration from the stock router
  inspect-trx.py         read-only inspection of the community .trx image
  decode-asus-cfg.py     read your old ASUS settings (never prints passwords)
  apply-wifi-password.py copy a Wi-Fi password from the backup to the router, unseen
  hardening.sh           ad blocking, DoH, firewall, LAN-only admin (runs on the router)
  guest-network.sh       isolated guest network (runs on the router)
  verify.sh              behaviour tests from your computer
```

## Safety principles used throughout

- **Back up first**, including the bootloader and the Wi-Fi calibration partitions.
- **Never paste passwords into an AI chat.** Scripts here move your Wi-Fi password
  from your backup to the router without displaying it.
- Use a **temporary SSH key** for any AI helper and remove it when finished.
- **Test behaviour, not just settings** ([`scripts/verify.sh`](scripts/verify.sh)).

## FAQ

**How do I install OpenWrt on the ASUS RT-AX59U?**
Follow [Install OpenWrt](docs/02-install-openwrt.md). It is a two-step flash: a community `.trx` stepping stone, then the official OpenWrt image.

**How do I block ads on the whole network with OpenWrt?**
`scripts/hardening.sh` sets up adblock-fast with roughly 447,000 blocked domains and DNS over HTTPS via Quad9 and Cloudflare Security.

**How do I set up a guest or IoT Wi-Fi network on OpenWrt?**
See [Guest network](docs/05-guest-network.md). It is internet-only, so smart-home devices can't reach your computers.

**Does this work on the RT-AX52, RT-AX57M or other ASUS routers?**
No. Use it for the RT-AX59U only.

**Can I brick the router?**
Yes. Back up the bootloader and calibration partitions first. The guide shows how.

## Tested on

One RT-AX59U, stock ASUS firmware 3.0.0.4.388, bootloader U-Boot 2022.04-rc1,
OpenWrt 24.10.0 community initramfs → official OpenWrt 25.12.6. Your unit's bootloader
version matters; the guide shows how to check it.

## License

MIT — see [LICENSE](LICENSE).
