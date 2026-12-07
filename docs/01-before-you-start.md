# 1. Before you start

## Decide whether to proceed

- **Bricking risk.** A failed flash can leave the router unusable. ASUS's own rescue
  tool often fails once OpenWrt has been installed, and the usual fallback needs
  opening the case and a serial adapter. Treat this as a one-way trip.
- **You'll lose the stock features** (AiProtection, AiMesh, ASUS cloud, etc.).
- **Keep another way online** (phone hotspot, a spare router) in case something fails.
- **Time:** about 1–2 hours if all goes well, plus extra for the Wi-Fi/guest setup.

## What you need

- Your RT-AX59U, powered from a stable outlet
- A computer with an **Ethernet** port (or a USB-C/dock Ethernet adapter) and a cable
- A temporary SSH-capable setup: macOS/Linux terminal (or WSL on Windows)
- Your router admin password
- About 30 MB free disk space

## Wired connection, Wi-Fi off

Flash over **Ethernet**, never Wi-Fi: the Wi-Fi restarts during the flash and a
dropped connection can corrupt it. Turn your computer's Wi-Fi off during the flash
so nothing falls back to it. If your dock's Ethernet shows "no link", check the
cable is in the router's **LAN** port (not the blue WAN) and try another cable.

## Back up

### a) Stock settings (from the router's web page)

Administration → Restore/Save/Upload Setting → **Save Setting**. This `.CFG` file
holds your Wi-Fi name and passwords. You'll reuse it in
[step 3](03-restore-wifi.md). **Keep it safe; it contains passwords.**

### b) Bootloader and Wi-Fi calibration (over SSH)

1. In the stock page: Administration → System → Service → **Enable SSH = LAN only**,
   note the SSH port, and either add an SSH key or enable password login.
2. Run:

   ```bash
   ./scripts/backup-partitions.sh admin@192.168.50.1 22 ~/router-backup
   ```

   (Use your router's address and SSH port. The script saves the **Bootloader**,
   **Factory** and **Factory2** partitions and checks each copy's checksum against the
   router.) These let you restore the Wi-Fi radio calibration if it's ever damaged.
3. The script deliberately does **not** copy the `nvram` partition — it contains
   credentials.

Store the backup folder **outside cloud-synced folders**.

## Check your bootloader

The OpenWrt wiki warns that OpenWrt **24.10.0 only works on units with U-Boot
2022.04-rc1** and may brick units with a newer U-Boot (2022.10+). Check yours:

```bash
ssh -p 22 admin@192.168.50.1 'dmesg | grep -i "U-Boot"; strings /dev/mtd0ro | grep -i "U-Boot 20" | head -3'
```

You want to see `U-Boot 2022.04-rc1`. If you see something newer, **stop** and
check the current OpenWrt wiki page for the RT-AX59U for updated instructions
before continuing.

## Download the official OpenWrt files

From `downloads.openwrt.org/releases/<version>/targets/mediatek/filogic/`:

- `openwrt-<version>-mediatek-filogic-asus_rt-ax59u-squashfs-sysupgrade.bin`
  (the permanent image)
- `sha256sums` — verify every download:

  ```bash
  grep rt-ax59u-squashfs-sysupgrade sha256sums | shasum -a 256 -c -
  ```

The first-install image comes from a different place; see the next step.

Next: [Install OpenWrt →](02-install-openwrt.md)
