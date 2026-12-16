#!/bin/sh
set -eu

cd /work/publish
[ ! -e /work/test-nvme.qcow2 ] || { echo 'Test disk already exists' >&2; exit 1; }
qemu-img create -f qcow2 /work/test-nvme.qcow2 32G
cp /usr/share/OVMF/OVMF_VARS_4M.fd /work/OVMF_VARS_imaging.fd
python3 -m http.server 8088 --bind 0.0.0.0 --directory /work > /work/http.log 2>&1 &
server=$!
qemu-system-x86_64 -machine q35,accel=kvm -cpu host -smp 2 -m 12288 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -drive if=pflash,format=raw,file=/work/OVMF_VARS_imaging.fd \
  -drive file=/work/test-nvme.qcow2,format=qcow2,if=none,id=disk \
  -device nvme,drive=disk,serial=TESTDISK \
  -netdev user,id=net0 -device e1000e,netdev=net0 \
  -kernel /work/publish/ubuntu-vmlinuz -initrd /work/publish/ubuntu-imaging-initrd \
  -append 'root=http://10.0.2.2:8088/publish/ubuntu-26.04-amd64.qcow2 bmaas_checksum_url=http://10.0.2.2:8088/SHA256SUMS ip=dhcp console=ttyS0,115200n8 coreweave_target_disk=/dev/nvme0n1' \
  -display none -monitor none -serial file:/work/imaging-test.log &
guest=$!
trap 'kill "$guest" "$server" 2>/dev/null || true; wait "$guest" 2>/dev/null || true; wait "$server" 2>/dev/null || true' EXIT

for attempt in $(seq 1 900); do
  if [ -f /work/imaging-test.log ] && grep -aq 'BMAAS: image written; rebooting' /work/imaging-test.log && grep -aq 'BMAAS: switch_root ' /work/imaging-test.log && grep -aq 'login:' /work/imaging-test.log; then
    echo 'Imaging and second boot reached login'
    exit 0
  fi
  if [ -f /work/imaging-test.log ] && grep -aq 'ERROR:' /work/imaging-test.log; then
    echo 'Imaging initrd reported an error' >&2
    exit 1
  fi
  kill -0 "$guest" || { echo 'Test VM exited' >&2; exit 1; }
  sleep 2
done
echo 'Imaging test timed out' >&2
exit 1
