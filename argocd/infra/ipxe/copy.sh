#!/usr/bin/env sh

rclone --config /etc/rclone/rclone.conf lsf \
      rustfs:vm-images/packer/ubuntu-26.04-amd64 \
      --recursive --files-only --include "*.qcow2" \
      --format tp > /tmp/builds

latest="$(sort -r /tmp/builds | head -n 1)"
test -n "$latest"
image="${latest#*;}"
prefix="${image%/*}"

echo "Copying ${image}"
rclone --config /etc/rclone/rclone.conf copyto \
    "rustfs:vm-images/packer/ubuntu-26.04-amd64/$image" \
    /usr/share/nginx/html/ubuntu-26.04-amd64.qcow2
rclone --config /etc/rclone/rclone.conf copyto \
    "rustfs:vm-images/packer/ubuntu-26.04-amd64/$prefix/SHA256SUMS" \
    /usr/share/nginx/html/SHA256SUMS

echo "Copying .diagnostic"
mkdir -p /usr/share/nginx/html/.diagnostic
rclone --config /etc/rclone/rclone.conf copyto \
    rustfs:vm-images/ipxe/rocky-10.1/vmlinuz \
    /usr/share/nginx/html/.diagnostic/vmlinuz
rclone --config /etc/rclone/rclone.conf copyto \
    rustfs:vm-images/ipxe/rocky-10.1/initrd.img \
    /usr/share/nginx/html/.diagnostic/initrd.img
