#!/bin/sh
# Ad/malware blocking, encrypted DNS and firewall hardening for OpenWrt 25.12.x.
# Runs ON THE ROUTER (BusyBox ash):
#   ssh root@192.168.1.1 'sh -s' < hardening.sh
# Optional environment variables (defaults shown):
#   LAN_IP=192.168.1.1       the router's LAN address (admin pages are bound to it)
#   TZ_NAME=UTC              e.g. Europe/Helsinki
#   TZ_STR=UTC0              e.g. EET-2EEST,M3.5.0/3,M10.5.0/4
#   FLOW_OFFLOAD=1           1 = software+hardware flow offloading (gigabit speed)
#                            0 = leave off (use this if you want SQM instead)
#
# Read this before running. Every step was run and checked by hand on a real
# RT-AX59U; the combined script itself is a convenience wrapper.
set -eu

LAN_IP=${LAN_IP:-192.168.1.1}
TZ_NAME=${TZ_NAME:-UTC}
TZ_STR=${TZ_STR:-UTC0}
FLOW_OFFLOAD=${FLOW_OFFLOAD:-1}

say() { printf '\n== %s\n' "$*"; }

say "Safety copy of current config"
tar czf /root/config-before-hardening.tar.gz /etc/config
ls -l /root/config-before-hardening.tar.gz

say "Installing packages (needs internet)"
apk update
apk add adblock-fast luci-app-adblock-fast https-dns-proxy luci-app-https-dns-proxy \
        gawk grep sed coreutils-sort

say "Encrypted DNS: Quad9 + Cloudflare Security (both block known-malicious domains)"
uci set https-dns-proxy.@https-dns-proxy[0].resolver_url='https://dns.quad9.net/dns-query'
uci set https-dns-proxy.@https-dns-proxy[0].bootstrap_dns='9.9.9.9,149.112.112.112,2620:fe::fe,2620:fe::9'
uci set https-dns-proxy.@https-dns-proxy[1].resolver_url='https://security.cloudflare-dns.com/dns-query'
uci set https-dns-proxy.@https-dns-proxy[1].bootstrap_dns='1.1.1.2,1.0.0.2,2606:4700:4700::1112,2606:4700:4700::1002'
uci commit https-dns-proxy
/etc/init.d/https-dns-proxy enable
/etc/init.d/https-dns-proxy restart

say "Ad / tracker / malware lists"
# Enable lists by NAME so this keeps working if the package reorders its defaults.
i=0
while uci -q get "adblock-fast.@file_url[$i]" >/dev/null; do
  name=$(uci -q get "adblock-fast.@file_url[$i].name" || true)
  case "$name" in
    "Hagezi - Pro"|"AdguardTeam - CNAME Trackers"|"CERT Polska - Dangerous Websites")
      uci set "adblock-fast.@file_url[$i].enabled=1"; echo "  enabled: $name" ;;
  esac
  i=$((i + 1))
done
uci set adblock-fast.config.enabled=1
uci commit adblock-fast
/etc/init.d/adblock-fast enable
/etc/init.d/adblock-fast restart

say "Management is LAN-only"
uci set dropbear.main.Interface='lan'
uci -q delete uhttpd.main.listen_http  || true
uci -q delete uhttpd.main.listen_https || true
uci add_list uhttpd.main.listen_http="$LAN_IP:80"
uci add_list uhttpd.main.listen_https="$LAN_IP:443"
uci set uhttpd.main.redirect_https='1'
# DNS only on the LAN and loopback (not on the public WAN address)
uci -q delete dhcp.@dnsmasq[0].interface || true
uci add_list dhcp.@dnsmasq[0].interface='lan'
uci add_list dhcp.@dnsmasq[0].interface='loopback'

say "Firewall"
uci set firewall.@defaults[0].drop_invalid='1'
# Stop answering pings from the internet
n=0
while uci -q get "firewall.@rule[$n]" >/dev/null; do
  if [ "$(uci -q get "firewall.@rule[$n].name")" = "Allow-Ping" ]; then
    uci set "firewall.@rule[$n].enabled=0"
  fi
  n=$((n + 1))
done
if [ "$FLOW_OFFLOAD" = "1" ]; then
  uci set firewall.@defaults[0].flow_offloading='1'
  uci set firewall.@defaults[0].flow_offloading_hw='1'
fi

say "Time zone"
uci set system.@system[0].zonename="$TZ_NAME"
uci set system.@system[0].timezone="$TZ_STR"

uci commit
say "Applying (the SSH session may pause briefly)"
/etc/init.d/system reload
/etc/init.d/dropbear restart
/etc/init.d/uhttpd restart
/etc/init.d/dnsmasq restart
/etc/init.d/firewall restart >/dev/null 2>&1 || true

say "Done"
echo "Ad blocking takes about a minute to load. Then test from your computer with verify.sh."
echo "To add your own blocked domains: uci add_list adblock-fast.config.blocked_domain=X;"
echo "uci commit adblock-fast; /etc/init.d/adblock-fast dl   (restart alone is not enough)."
