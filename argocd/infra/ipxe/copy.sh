#!/usr/bin/env sh

rclone --config /etc/rclone/rclone.conf lsf \
      rustfs:vm-images/packer/ubuntu-26.04-amd64 \
      --recursive --files-only --include "VERIFIED" \
      --format tp > /tmp/builds

latest="$(sort -r /tmp/builds | head -n 1)"
if [ -n "$latest" ]; then
  marker="${latest#*;}"
  prefix="${marker%/*}"
else
  prefix=852a8e9c-ae2f-4efa-b4ba-2fa3be2cfdeb
fi

echo "Copying ${prefix}"
rclone --config /etc/rclone/rclone.conf copyto \
    "rustfs:vm-images/packer/ubuntu-26.04-amd64/$prefix/ubuntu-26.04-amd64.qcow2" \
    /usr/share/nginx/html/ubuntu-26.04-amd64.qcow2
rclone --config /etc/rclone/rclone.conf copyto \
    "rustfs:vm-images/packer/ubuntu-26.04-amd64/$prefix/SHA256SUMS" \
    /usr/share/nginx/html/SHA256SUMS

if grep -q '  ubuntu-vmlinuz$' /usr/share/nginx/html/SHA256SUMS; then
  rclone --config /etc/rclone/rclone.conf copyto \
      "rustfs:vm-images/packer/ubuntu-26.04-amd64/$prefix/ubuntu-vmlinuz" \
      /usr/share/nginx/html/ubuntu-vmlinuz
  rclone --config /etc/rclone/rclone.conf copyto \
      "rustfs:vm-images/packer/ubuntu-26.04-amd64/$prefix/ubuntu-imaging-initrd" \
      /usr/share/nginx/html/ubuntu-imaging-initrd
fi

(cd /usr/share/nginx/html && sha256sum -c SHA256SUMS)

echo "Copying .diagnostic"
mkdir -p /usr/share/nginx/html/.diagnostic
rclone --config /etc/rclone/rclone.conf copyto \
    rustfs:vm-images/ipxe/rocky-10.1/vmlinuz \
    /usr/share/nginx/html/.diagnostic/vmlinuz
rclone --config /etc/rclone/rclone.conf copyto \
    rustfs:vm-images/ipxe/rocky-10.1/initrd.img \
    /usr/share/nginx/html/.diagnostic/initrd.img
