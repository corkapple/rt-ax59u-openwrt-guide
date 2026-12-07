#!/usr/bin/env bash
# Back up the bootloader and Wi-Fi calibration partitions from the STOCK ASUS
# RT-AX59U over SSH (read-only), and verify each copy against the router.
#
# Usage: backup-partitions.sh USER@HOST PORT OUT_DIR [IDENTITY_FILE]
#   e.g. backup-partitions.sh admin@192.168.50.1 22 ~/router-backup
#
# NOTE: this deliberately does NOT copy the "nvram" partition: it holds credentials.
# Store OUT_DIR outside cloud-synced folders.
set -euo pipefail

if [ $# -lt 3 ]; then
  echo "Usage: $0 USER@HOST PORT OUT_DIR [IDENTITY_FILE]" >&2
  exit 2
fi
TARGET=$1 PORT=$2 OUT=$3 IDENT=${4:-}

ssh_opts=(-p "$PORT" -o ConnectTimeout=8)
[ -n "$IDENT" ] && ssh_opts+=(-i "$IDENT" -o IdentitiesOnly=yes)
rs() { ssh "${ssh_opts[@]}" "$TARGET" "$@"; }

mkdir -p "$OUT"
chmod 700 "$OUT"

echo "Reading partition table..."
mtd=$(rs 'cat /proc/mtd')
echo "$mtd"

# Partition names on this router: Bootloader, Factory, Factory2
for name in Bootloader Factory Factory2; do
  num=$(printf '%s\n' "$mtd" | awk -v n="\"$name\"" '$4==n {sub(/mtd/,"",$1); sub(/:/,"",$1); print $1}')
  if [ -z "$num" ]; then
    echo "Partition '$name' not found in /proc/mtd - is this the stock RT-AX59U firmware?" >&2
    exit 1
  fi
  file="$OUT/mtd${num}_${name}.bin"
  rs "cat /dev/mtd${num}ro" > "$file"
  remote=$(rs "md5sum /dev/mtd${num}ro" | awk '{print $1}')
  if command -v md5sum >/dev/null 2>&1; then local_sum=$(md5sum "$file" | awk '{print $1}'); else local_sum=$(md5 -q "$file"); fi
  if [ "$remote" = "$local_sum" ]; then
    echo "OK    $name (mtd$num) $(wc -c < "$file") bytes, checksum matches"
  else
    echo "FAIL  $name (mtd$num): checksum mismatch ($remote vs $local_sum)" >&2
    exit 1
  fi
done
chmod 600 "$OUT"/*.bin
echo "Done. Backups are in $OUT"
