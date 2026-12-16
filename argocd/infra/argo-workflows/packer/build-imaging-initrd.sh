#!/bin/sh
set -eu

cd /work
iso=$(find /work/cache -type f -name '*.iso' -print)
[ "$(printf '%s\n' "$iso" | wc -l)" -eq 1 ] && [ -f "$iso" ] || exit 1
mkdir -p /work/publish /work/imaging-overlay/bmaas/bin /work/imaging-overlay/bmaas/lib /work/imaging-overlay/bmaas/lib64
xorriso -osirrox on -indev "$iso" -extract /casper/vmlinuz /work/publish/ubuntu-vmlinuz -extract /casper/initrd /work/base-initrd

cp /config/imaging-init /work/imaging-overlay/init
cp /config/udhcpc.script /work/imaging-overlay/bmaas/udhcpc.script
cp /usr/bin/busybox /work/imaging-overlay/bmaas/bin/busybox
cp /usr/bin/qemu-img /work/imaging-overlay/bmaas/bin/qemu-img
chmod 0755 /work/imaging-overlay/init /work/imaging-overlay/bmaas/udhcpc.script
for app in sh mount umount cat sleep mkdir modprobe ip udhcpc wget sha256sum awk sync reboot; do
  ln -s busybox "/work/imaging-overlay/bmaas/bin/$app"
done
ldd /usr/bin/qemu-img | awk '/=> \// {print $3} /^\// {print $1}' | while read -r lib; do
  cp -L "$lib" /work/imaging-overlay/bmaas/lib/
done
cp -L /lib64/ld-linux-x86-64.so.2 /work/imaging-overlay/bmaas/lib64/ld-linux-x86-64.so.2
/work/imaging-overlay/bmaas/lib64/ld-linux-x86-64.so.2 \
  --library-path /work/imaging-overlay/bmaas/lib \
  /work/imaging-overlay/bmaas/bin/qemu-img --version

(
  cd /work/imaging-overlay
  find . -print | cpio -o -H newc | gzip -c > /work/imaging-overlay.cpio.gz
)
cp /work/base-initrd /work/publish/ubuntu-imaging-initrd
cat /work/imaging-overlay.cpio.gz >> /work/publish/ubuntu-imaging-initrd
