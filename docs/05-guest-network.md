# 5. Guest / smart-home network

Put robot vacuums, smart plugs, TVs and visitors on a separate Wi-Fi that can reach
the internet but **not** your computers, phones or the router's admin pages.

## What you get

- Its own subnet (default `192.168.20.0/24`) and DHCP
- Firewall zone `guest`: **internet only**, plus DNS and DHCP from the router
- Client isolation: guest devices can't see each other
- The same ad/malware blocking as your main network, and no DNS bypass
- 2.4 GHz only by default (what most IoT gadgets use)

## Keep your old name and password

Reusing the old guest network's name and password means existing devices reconnect
on their own with no re-pairing. Find the old name with
[`scripts/decode-asus-cfg.py`](../scripts/decode-asus-cfg.py) (look for the guest SSID
and whether it was enabled).

## Create it

```bash
ssh root@192.168.1.1 \
  'GUEST_SSID="Your-Old-Guest-Name" GUEST_NET=192.168.20 sh -s' < scripts/guest-network.sh
```

The Wi-Fi stays **disabled** until you set the password, so nothing is open.

## Set the password (you run this)

```bash
python3 -I scripts/apply-wifi-password.py \
  --cfg ~/router-backup/Settings_RT-AX59U.CFG \
  --host root@192.168.1.1 --identity ~/router_ai_key --target guest
```

It copies the guest password from the old backup, unseen, and enables the network.
Or type it yourself in LuCI: Network → Wireless → the guest network → Edit →
Wireless Security.

## Check it

- Your vacuum/gadgets show as online in their apps.
- `iwinfo` on the router lists the guest SSID, and a lease appears in
  `/tmp/dhcp.leases` in the `192.168.20.x` range.
- From a guest device you can browse the internet but can't open your router
  (`192.168.1.1`) or other devices on your main network.

## A common gotcha

Some smart-home apps find their device **on the local network** instead of via the
manufacturer's cloud. Those won't work across the guest boundary. Most vacuum apps use
the cloud and are fine. If one needs local discovery, add a narrow firewall rule
allowing your phone's address to reach just that device's address, not the whole
subnet.

Next: [Verify and maintain →](06-verify-and-maintain.md)
