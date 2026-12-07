# 2. Install OpenWrt

The install is two flashes:

1. Load a **temporary** OpenWrt (an "initramfs" image) through the stock ASUS page.
2. From that temporary OpenWrt, flash the **official permanent** image. This wipes
   the temporary one.

## Why not just upload the official image?

The ASUS page only accepts ASUS's `.trx` wrapper. OpenWrt's official first-install
image for this router (`...-initramfs-kernel.bin`) is a different format
(a U-Boot "FIT" image). Uploading it fails at about 24% with *"Firmware upgrade
unsuccessful"*. That is harmless: the router stays on stock firmware.

The OpenWrt wiki's documented way around this is a community-built `.trx` from a
personal Google Drive link on the
[RT-AX59U wiki page](https://openwrt.org/toh/asus/rt-ax59u). It is **not** an
official OpenWrt build.

## 2.1 Get the community `.trx` yourself

Download it from the link on the wiki page, in your **browser**, into an empty
folder. Do not let an AI or script fetch it for you.

## 2.2 Inspect it before you trust it

```bash
python3 -I scripts/inspect-trx.py ~/Downloads/openwrt-24_rt-ax59u-initramfs.trx
```

What this tells you:

- It's a valid U-Boot image wrapper with matching checksums (not truncated/corrupt).
- Inside is an OpenWrt FIT image: kernel version, device tree, build date.
- Optionally (`--official FILE`) whether it matches an official initramfs byte-for-byte.

What it **cannot** tell you: whether the compiled programs inside are free of
tampering. In the real run, the file turned out to be a **self-compiled OpenWrt
24.10.0** (not byte-identical to the official image) with extra packages including
a web terminal that auto-starts with a **blank root password**. A read-through of its
startup scripts and configs showed nothing malicious, but that is a read-through, not
a malware audit.

**Accept that risk or stop here.** The temporary image only runs for a few minutes
(it's replaced in 2.5). While it runs, keep the router off your main network and
connected to only your computer.

## 2.3 Upload the `.trx`

1. Computer on **Ethernet**, Wi-Fi off.
2. Stock page: Administration → **Firmware Upgrade** → choose the `.trx` → Upload.
3. Wait. When it says *"Firmware upgrade is done. Please reboot manually."* click
   **Reboot** at the top of the page.
4. After ~2–3 minutes, your computer should get an address like `192.168.1.x` and the
   router answers at **`192.168.1.1`** (OpenWrt's default).

If the router comes back on the old address, the new image didn't boot. Stop and
read the troubleshooting section.

## 2.4 Check you're on OpenWrt

```bash
ping -c2 192.168.1.1
ssh root@192.168.1.1 'cat /etc/openwrt_release'
```

(The temporary image allows a blank-password SSH login.)

## 2.5 Flash the official permanent image

Copy the image over and verify its checksum **on the router** before using it:

```bash
cat openwrt-<version>-mediatek-filogic-asus_rt-ax59u-squashfs-sysupgrade.bin \
  | ssh root@192.168.1.1 'cat > /tmp/sysupgrade.bin'
ssh root@192.168.1.1 'sha256sum /tmp/sysupgrade.bin; sysupgrade -T /tmp/sysupgrade.bin && echo TEST_OK'
```

The checksum must match the official `sha256sums`, and `sysupgrade -T` must say
`TEST_OK`. Only then:

```bash
ssh root@192.168.1.1 'sysupgrade -n /tmp/sysupgrade.bin'
```

`-n` means *don't keep settings*, which wipes the temporary community image. The
SSH session drops; that's expected. The router reboots on its own in a few minutes.

## 2.6 After the flash

1. Open `http://192.168.1.1` and **set a root password immediately**
   (System → Administration → Router Password).
2. Check **Status → Overview** shows the version you flashed (for example
   *OpenWrt 25.12.6*).
3. Notice what changed: SSH no longer allows a blank password, and the web terminal
   from the temporary image is gone (port 7681 closed).

## Troubleshooting

- **Upload rejected / "unsuccessful":** you used the wrong file. Router is unchanged.
- **Router silent for 10+ minutes:** don't power-cycle yet. Look at the LEDs.
- **OpenWrt failsafe mode:** hold the reset button as OpenWrt boots (when the LED
  starts flashing) and connect by Ethernet to `192.168.1.1` for a minimal recovery shell
  (per the OpenWrt docs; not tested here).
- **Back to stock ASUS:** the wiki mentions `facinstall` from inside OpenWrt, but the
  forum reports that the ASUS recovery tool often fails after OpenWrt. Plan on
  serial access for a real brick.
- **Serial + TFTP recovery:** needs opening the case and a **3.3 V** USB-serial
  adapter (never 5 V). Press `4` at boot to stop autoboot, then load an image over
  TFTP. See the wiki and forum for details; this guide didn't need it.

Next: [Restore your Wi-Fi →](03-restore-wifi.md)
