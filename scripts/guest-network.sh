#!/bin/sh
# Create an isolated guest / smart-home Wi-Fi on OpenWrt 25.12.x (2.4 GHz).
# Runs ON THE ROUTER:
#   ssh root@192.168.1.1 'GUEST_SSID="My-Guest" GUEST_NET=192.168.20 sh -s' < guest-network.sh
#
#   GUEST_SSID  required: name of the guest network (reuse your old one so devices reconnect)
#   GUEST_NET   optional: first three octets of the guest subnet (default 192.168.20)
#
# The Wi-Fi is left DISABLED until you set its password, so nothing is ever open:
#   python3 -I apply-wifi-password.py --cfg BACKUP.CFG --host root@ROUTER --target guest
# or type it in LuCI (Network > Wireless).
set -eu

: "${GUEST_SSID:?set GUEST_SSID}"
GUEST_NET=${GUEST_NET:-192.168.20}

tar czf /root/config-before-guest.tar.gz /etc/config

# --- network: an empty bridge that the Wi-Fi attaches to ---------------------------
uci set network.br_guest=device
uci set network.br_guest.type='bridge'
uci set network.br_guest.name='br-guest'
uci set network.br_guest.bridge_empty='1'
uci set network.guest=interface
uci set network.guest.proto='static'
uci set network.guest.device='br-guest'
uci set network.guest.ipaddr="$GUEST_NET.1"
uci set network.guest.netmask='255.255.255.0'

# --- DHCP: guest devices get 100-199, no IPv6 --------------------------------------
uci set dhcp.guest=dhcp
uci set dhcp.guest.interface='guest'
uci set dhcp.guest.start='100'
uci set dhcp.guest.limit='100'
uci set dhcp.guest.leasetime='12h'
uci set dhcp.guest.dhcpv6='disabled'
uci set dhcp.guest.ra='disabled'
uci -q del_list dhcp.@dnsmasq[0].interface='guest' || true
uci add_list dhcp.@dnsmasq[0].interface='guest'

# --- firewall: internet only, plus DNS and DHCP from the router ---------------------
uci set firewall.guest=zone
uci set firewall.guest.name='guest'
uci set firewall.guest.network='guest'
uci set firewall.guest.input='REJECT'
uci set firewall.guest.output='ACCEPT'
uci set firewall.guest.forward='REJECT'
uci set firewall.guest_wan=forwarding
uci set firewall.guest_wan.src='guest'
uci set firewall.guest_wan.dest='wan'
uci set firewall.guest_dns=rule
uci set firewall.guest_dns.name='Allow-DNS-Guest'
uci set firewall.guest_dns.src='guest'
uci set firewall.guest_dns.dest_port='53'
uci set firewall.guest_dns.proto='tcp udp'
uci set firewall.guest_dns.target='ACCEPT'
uci set firewall.guest_dhcp=rule
uci set firewall.guest_dhcp.name='Allow-DHCP-Guest'
uci set firewall.guest_dhcp.src='guest'
uci set firewall.guest_dhcp.dest_port='67'
uci set firewall.guest_dhcp.proto='udp'
uci set firewall.guest_dhcp.family='ipv4'
uci set firewall.guest_dhcp.target='ACCEPT'

# --- Wi-Fi: 2.4 GHz, client isolation, disabled until the password is set ----------
uci set wireless.guest_radio0=wifi-iface
uci set wireless.guest_radio0.device='radio0'
uci set wireless.guest_radio0.mode='ap'
uci set wireless.guest_radio0.network='guest'
uci set wireless.guest_radio0.ssid="$GUEST_SSID"
uci set wireless.guest_radio0.encryption='sae-mixed'
uci set wireless.guest_radio0.ieee80211w='1'
uci set wireless.guest_radio0.isolate='1'
uci set wireless.guest_radio0.disabled='1'

# --- keep the ad filter and DNS redirect applied to the guest network too ---------
uci set https-dns-proxy.config.force_dns_src_interface='lan,guest'
uci -q delete adblock-fast.config.force_dns_interface || true
uci add_list adblock-fast.config.force_dns_interface='lan'
uci add_list adblock-fast.config.force_dns_interface='guest'

uci commit
/etc/init.d/network reload
sleep 5
/etc/init.d/dnsmasq restart
/etc/init.d/firewall restart >/dev/null 2>&1 || true
/etc/init.d/https-dns-proxy restart
/etc/init.d/adblock-fast restart >/dev/null 2>&1 || true

echo "Guest network created (disabled). Interface up: $(ifstatus guest | jsonfilter -e '@.up')"
echo "Now set the guest Wi-Fi password to enable it."
