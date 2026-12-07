# 4. Ad blocking, encrypted DNS and hardening

[`scripts/hardening.sh`](../scripts/hardening.sh) does all of this in one go. Read it
first (it's short and commented), then run it on the router. Below is what each part
does and why.

## Run it

Your router needs internet (WAN plugged in) so it can download packages.

```bash
ssh root@192.168.1.1 'sh -s' < scripts/hardening.sh
```

Optional settings go in front as environment variables (all have defaults):

```bash
ssh root@192.168.1.1 \
  'TZ_NAME=Europe/Helsinki TZ_STR="EET-2EEST,M3.5.0/3,M10.5.0/4" LAN_IP=192.168.1.1 FLOW_OFFLOAD=1 sh -s' \
  < scripts/hardening.sh
```

It saves a copy of your config to `/root/config-before-hardening.tar.gz` first.

## What it does

### Ad / tracker / malware blocking (adblock-fast)

Installs `adblock-fast` and enables three lists: **Hagezi Pro** (ads, trackers,
malware), **AdGuard CNAME Trackers** (trackers hiding behind other names) and
**CERT Polska Dangerous Websites**. About 447,000 domains are blocked network-wide
by answering "doesn't exist" for them.

> Blocking works per domain **and its subdomains** only as the lists define them.
> For example `accounts.doubleclick.net` can be blocked while `doubleclick.net`
> itself is not. Use the allow/block fields to add your own.

To add your own blocked domain:

```sh
uci add_list adblock-fast.config.blocked_domain='example-tracker.net'
uci commit adblock-fast
/etc/init.d/adblock-fast dl        # rebuild the list; "restart" is NOT enough
```

If a site breaks, allow it in LuCI → Services → Adblock Fast → Allowed Domains.

### Encrypted DNS (https-dns-proxy)

Your router asks Quad9 and Cloudflare Security (both block known-malicious domains)
over HTTPS, so your ISP can't read or tamper with your lookups.

### No DNS bypass

Devices that try their own DNS (for example `8.8.8.8`) are redirected to the router,
and DNS-over-TLS (port 853) is blocked, so a gadget can't quietly skip the filter.
Apps that use their own encrypted DNS over normal HTTPS (some browsers, iCloud
Private Relay) can still bypass it; only a browser-level blocker catches those.

### Management is LAN-only

- SSH (`dropbear`) listens on the LAN only
- The web interface listens on the LAN address only and **redirects HTTP to HTTPS**
- DNS (`dnsmasq`) listens on the LAN and loopback only (not on your public WAN address)

### Firewall

- invalid packets dropped, SYN-flood protection on
- WAN ping replies off
- all inbound traffic from the internet rejected (the default)

### Speed

With `FLOW_OFFLOAD=1` it turns on **software + hardware flow offloading**, which lets
the router chip move gigabit traffic without loading the CPU. Skip it (`FLOW_OFFLOAD=0`)
if you want SQM/bufferbloat control instead; the two don't mix. On a 1 Gbit line with
no lag, offloading is the better fit.

### Time zone

Sets the zone you pass in (so logs and schedules use local time).

## After running it

- Open LuCI (`https://192.168.1.1`): Services → Adblock Fast should say **Active**
  and show the number of blocked domains.
- Run [`scripts/verify.sh`](../scripts/verify.sh) — see
  [step 6](06-verify-and-maintain.md).
- **If you change the LAN address later**, the web interface is bound to the old
  one; update `uhttpd.main.listen_https` / `listen_http`.

Next: [Guest / smart-home network →](05-guest-network.md)
