#!/usr/bin/env bash
# Behaviour tests for the router's ad blocking and hardening. Run from a computer
# on the router's LAN (needs `dig` and `curl`).
#
# Usage: verify.sh [ROUTER_IP] [BLOCKED_DOMAIN] [TRACKER_DOMAIN]
#   defaults: 192.168.1.1  accounts.doubleclick.net  afs.googleadservices.com
# Pick blocked domains that are really on your enabled lists (a bare parent domain
# may not be blocked even if its subdomains are).
set -u

ROUTER=${1:-192.168.1.1}
AD=${2:-accounts.doubleclick.net}
TRACKER=${3:-afs.googleadservices.com}
fail=0

answer() { dig +short +time=3 +tries=1 "$@" 2>/dev/null | grep -vE '^;|^(0\.0\.0\.0|::)?$' | head -1; }
check()  { # name, expected(yes|no), actual-value
  if { [ "$2" = yes ] && [ -n "$3" ]; } || { [ "$2" = no ] && [ -z "$3" ]; }; then
    printf 'PASS  %s\n' "$1"
  else
    printf 'FAIL  %s  (got: %s)\n' "$1" "${3:-<empty>}"; fail=1
  fi
}

check "1 normal site resolves"                       yes "$(answer openwrt.org @"$ROUTER")"
check "2 ad domain is blocked ($AD)"                 no  "$(answer "$AD" @"$ROUTER")"
check "3 tracker domain is blocked ($TRACKER)"       no  "$(answer "$TRACKER" @"$ROUTER")"
check "4 bypass via 8.8.8.8 still filtered"          no  "$(answer "$AD" @8.8.8.8)"
check "5 bypass via 1.1.1.1 over TCP still filtered" no  "$(answer +tcp "$AD" @1.1.1.1)"

# curl rather than nc: nc's timeout flags differ between macOS and Linux.
connect=$(curl -sk -o /dev/null --connect-timeout 3 -m 5 -w '%{time_connect}' https://1.1.1.1:853/ 2>/dev/null)
if [ -n "${connect//[0.,]/}" ]; then
  echo "FAIL  6 DNS-over-TLS (853) is NOT blocked"; fail=1
else
  echo "PASS  6 DNS-over-TLS (853) is blocked"
fi

canary=$(dig +time=3 +tries=1 use-application-dns.net @"$ROUTER" 2>/dev/null | grep -o 'status: [A-Z]*')
if [ "$canary" = "status: NXDOMAIN" ]; then echo "PASS  7 Firefox DoH canary returns NXDOMAIN"
else echo "FAIL  7 Firefox DoH canary: ${canary:-no answer}"; fail=1; fi

code=$(curl -s -o /dev/null -m 5 -w '%{http_code}' "http://$ROUTER/" 2>/dev/null)
case "$code" in 301|302|307|308) echo "PASS  8 HTTP redirects to HTTPS ($code)";;
  *) echo "FAIL  8 HTTP did not redirect (got $code)"; fail=1;; esac

code=$(curl -sk -o /dev/null -m 5 -w '%{http_code}' "https://$ROUTER/" 2>/dev/null)
[ "$code" = 200 ] && echo "PASS  9 admin page answers over HTTPS" || { echo "FAIL  9 admin page (got $code)"; fail=1; }

echo
if [ $fail -eq 0 ]; then echo "All checks passed."; else echo "Some checks failed - see above."; fi
echo "Tip: after a reboot wait ~1 minute for ad blocking to load, then run again."
exit $fail
