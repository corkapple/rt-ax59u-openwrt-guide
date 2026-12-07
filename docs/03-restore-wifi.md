# 3. Restore your Wi-Fi

OpenWrt starts with Wi-Fi **off** and a generic name. You want your old network name
and password back so phones, TVs and your vacuum reconnect without re-pairing.

The stock `.CFG` backup is in an ASUS-specific obfuscated format that OpenWrt can't
import, so we read the values out ourselves.

## 3.1 See what's in your old settings (no passwords shown)

```bash
python3 -I scripts/decode-asus-cfg.py ~/router-backup/Settings_RT-AX59U.CFG
```

It prints non-secret settings only: Wi-Fi names, security mode, country code,
channels, LAN range, whether a guest network was enabled. For passwords it prints
only that one exists and how long it is.

## 3.2 Set name, security and country (on OpenWrt)

Log in over SSH (key login recommended, see [AI-GUIDE](../AI-GUIDE.md)) and set both
radios. Replace the values with yours from step 3.1.

```sh
for r in radio0 radio1; do
  uci set wireless.$r.country='XX'            # your two-letter country code
  uci set wireless.$r.channel='auto'
  uci set wireless.default_$r.ssid='YOUR-SSID'
  uci set wireless.default_$r.encryption='sae-mixed'   # WPA2/WPA3 mixed
  uci set wireless.default_$r.ieee80211w='1'           # protected management frames
  uci set wireless.default_$r.disabled='1'             # stays off until the key is set
done
uci commit wireless
```

`radio0` is 2.4 GHz and `radio1` is 5 GHz on this router. The country code matters:
it sets legal channels and power. Don't copy "EU" from an ASUS backup — OpenWrt needs
a real two-letter code.

## 3.3 Copy the password without anyone seeing it

Run this **yourself, in your own terminal** (an AI should not):

```bash
python3 -I scripts/apply-wifi-password.py \
  --cfg ~/router-backup/Settings_RT-AX59U.CFG \
  --host root@192.168.1.1 --identity ~/router_ai_key --target main
```

It reads the 2.4 GHz and 5 GHz passwords from the backup, sends them to the router
over SSH standard input (never on a command line, never printed), enables both radios
and reloads Wi-Fi.

Prefer to type the password yourself? In LuCI: Network → Wireless → Edit each radio →
Wireless Security → enter the password → Save → Enable → Save & Apply.

## 3.4 Pick a good 2.4 GHz channel

Automatic selection sometimes lands on channel 13, which some older devices can't
use. Scan and pick the quietest of 1, 6 or 11:

```sh
iwinfo phy0-ap0 scan | grep -E "Channel:|Signal:"
uci set wireless.radio0.channel='6'; uci commit wireless; wifi reload radio0
```

## 3.5 Make your passphrase strong

If your old password was short (under ~16 characters), now is a good time to change
it to a long random passphrase. Remember you'll then re-enter it on every device.

Next: [Ad blocking and hardening →](04-hardening.md)
