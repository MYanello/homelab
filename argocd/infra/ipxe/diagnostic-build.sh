#!/bin/sh
set -eu

output=/usr/share/nginx/html
work="$output/.diagnostic"
mkdir -p "$work/overlay"

printf '%s  %s\n' \
  242531e62b1170f3306a6b903033f44ae7cf68f2a610142bdb5281249a1e6607 "$work/vmlinuz" \
  07ec303514509b4ddbfe8df90f65dddaf48519f25b416a2a5368903fe39c627a "$work/initrd.img" | sha256sum -c -

cp /opt/diagnostic/diagnostic-init "$work/overlay/init"
chmod 0755 "$work/overlay/init"
(
  cd "$work/overlay"
  printf 'init\n' | cpio -o -H newc | gzip -c > "$work/overlay.cpio.gz"
)

mv "$work/vmlinuz" "$output/rocky-10.1-vmlinuz"
mv "$work/initrd.img" "$output/rocky-10.1-diagnostic.img"
cat "$work/overlay.cpio.gz" >> "$output/rocky-10.1-diagnostic.img"
cp /opt/diagnostic/diagnostic.ipxe "$output/diagnostic.ipxe"
