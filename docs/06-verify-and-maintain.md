# 6. Verify and maintain

Settings can say one thing while the router does another. Test the behaviour.

## Verify

From your computer, on the router's LAN:

```bash
./scripts/verify.sh 192.168.1.1
```

It checks, and prints PASS/FAIL for each:

1. normal sites resolve
2. a blocked ad domain gets no answer
3. a blocked tracker domain gets no answer
4. asking `8.8.8.8` directly is still filtered (redirected to the router)
5. the same over TCP to `1.1.1.1`
6. DNS-over-TLS (port 853) is blocked
7. Firefox's DoH "canary" domain returns NXDOMAIN (tells browsers to use your DNS)
8. HTTP redirects to HTTPS
9. admin pages answer on the LAN

On the router itself, also confirm that nothing listens on the internet side:

```sh
netstat -tuln | awk 'NR>2{print $4}' | grep -vE '^(127\.|192\.168\.|::1|fd|fe80)'
```

You want that to print nothing (apart from DHCP's port 67/546/547 broadcasts).

### Test pages and their limits

Online ad-block test pages (like adblock.turtlecute.org) are useful but can mislead:

- A **DNS blocker can't pass the "cosmetic filter" or "ad script" tests**, which look at
  what appears *inside* a page. Only a browser blocker (uBlock Origin, AdGuard,
  1Blocker) does. Expect roughly 95% from a router alone.
- A browser with its own built-in blocker will score higher than the router deserves.
- macOS/Safari cache DNS answers. After changing blocklists, flush:
  `sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder`, then restart the browser.
- iCloud Private Relay and some browsers use encrypted DNS of their own and skip the router.

## Remove the helper key

If you gave an AI (or yourself) a temporary SSH key:

- OpenWrt: LuCI → System → Administration → SSH-Keys → delete the line, or on the router
  `sed -i '/ai-session/d' /etc/dropbear/authorized_keys`
- Delete the key files on your computer.
- Confirm it no longer works: `ssh -i ~/router_ai_key root@192.168.1.1` should say
  *Permission denied*.

## Clean up files

- Delete the downloaded `.trx` and any leftover `.bin` files you no longer need.
- Your stock `.CFG` and router config backups contain passwords. Keep **one** copy
  somewhere private, outside cloud-synced folders, and delete the rest.

## Keep it healthy

- **Monthly:** check for updates in LuCI (System → Software → Update lists → Upgrade)
  or `apk update && apk upgrade` over SSH, then reboot. OpenWrt releases security
  fixes; there's no automatic update by default.
- **After a reboot**, ad blocking takes about a minute to load; test after waiting.
- **When a site breaks:** allow its domain in Adblock Fast, don't turn blocking off.
- **Passwords:** use a long random Wi-Fi passphrase (16+ characters) and a strong
  router admin password.
- **Optional hardening:** SSH key-only login (turn password login off once your own
  key works), and `banip` to block known-malicious IP addresses.

## Known limits (be honest with yourself)

- DNS filtering can't see inside encrypted apps or block ads within a page.
- If your ISP gives no IPv6, the router only hands out a private IPv6 range. That's harmless.
- A work VPN may use your employer's DNS and bypass the router's filtering while connected.
- You're now running community firmware: you own the updates.
