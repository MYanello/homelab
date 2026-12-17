#!/bin/sh
set -eu

cd /work/publish
[ ! -e /work/test-nvme.qcow2 ] || { echo 'Test disk already exists' >&2; exit 1; }

ssh_dir=$(mktemp -d /tmp/packer-imaging-ssh.XXXXXX)
seed=/work/cloud-init/imaging-test
seed_path=/cloud-init/imaging-test
ssh_log=/work/imaging-ssh.log
server=
guest=

cleanup() {
  for pid in "$guest" "$server"; do
    if [ -n "$pid" ]; then
      kill "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
    fi
  done
  rm -f "$ssh_dir/id_ed25519" "$ssh_dir/id_ed25519.pub" "$ssh_dir/known_hosts"
  rmdir "$ssh_dir"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

ssh-keygen -q -t ed25519 -N '' -f "$ssh_dir/id_ed25519"
mkdir -p "$seed"
printf 'instance-id: imaging-test\nlocal-hostname: imaging-test\n' > "$seed/meta-data"
test_key=$(cat "$ssh_dir/id_ed25519.pub")
cat > "$seed/user-data" <<EOF
#cloud-config
users:
  - name: packer-smoke
    shell: /bin/sh
    lock_passwd: true
    ssh_authorized_keys:
      - $test_key
ssh_pwauth: false
EOF

qemu-img create -f qcow2 /work/test-nvme.qcow2 32G
cp /usr/share/OVMF/OVMF_VARS_4M.fd /work/OVMF_VARS_imaging.fd
python3 -m http.server 8088 --bind 0.0.0.0 --directory /work > /work/http.log 2>&1 &
server=$!
qemu-system-x86_64 -machine q35,accel=kvm -cpu host -smp 2 -m 12288 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -drive if=pflash,format=raw,file=/work/OVMF_VARS_imaging.fd \
  -drive file=/work/test-nvme.qcow2,format=qcow2,if=none,id=disk \
  -device nvme,drive=disk,serial=TESTDISK \
  -smbios type=1,serial=imaging-test \
  -netdev user,id=net0,hostfwd=tcp:127.0.0.1:2222-:22 -device e1000e,netdev=net0 \
  -kernel /work/publish/ubuntu-vmlinuz -initrd /work/publish/ubuntu-imaging-initrd \
  -append 'root=http://10.0.2.2:8088/publish/ubuntu-26.04-amd64.qcow2 bmaas_checksum_url=http://10.0.2.2:8088/SHA256SUMS ip=dhcp ds=nocloud;s=http://10.0.2.2:8088/cloud-init/__dmi.system-serial-number__/ console=ttyS0,115200n8 coreweave_target_disk=/dev/nvme0n1' \
  -display none -monitor none -serial file:/work/imaging-test.log &
guest=$!

seed_fetched() {
  grep -aqF "\"GET $seed_path/$1 HTTP/1.1\" 200 " /work/http.log
}

deadline=$(( $(date +%s) + 1800 ))
while [ "$(date +%s)" -lt "$deadline" ]; do
  if [ -f /work/imaging-test.log ] && grep -aq 'ERROR:' /work/imaging-test.log; then
    echo 'Imaging initrd reported an error' >&2
    exit 1
  fi
  kill -0 "$guest" || { echo 'Test VM exited' >&2; exit 1; }
  kill -0 "$server" || { echo 'Test HTTP server exited' >&2; exit 1; }
  if [ -f /work/imaging-test.log ] &&
    grep -aqF 'BMAAS: image written; rebooting' /work/imaging-test.log &&
    grep -aqF 'BMAAS: switch_root ' /work/imaging-test.log &&
    grep -aqF 'login:' /work/imaging-test.log &&
    seed_fetched meta-data && seed_fetched user-data &&
    ssh -F /dev/null -i "$ssh_dir/id_ed25519" -p 2222 \
      -o BatchMode=yes -o IdentitiesOnly=yes -o ConnectTimeout=3 \
      -o ServerAliveInterval=3 -o ServerAliveCountMax=1 \
      -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$ssh_dir/known_hosts" \
      packer-smoke@127.0.0.1 true > "$ssh_log" 2>&1; then
    echo 'Imaging, second boot, NoCloud seed fetch, and SSH login verified'
    exit 0
  fi
  sleep 2
done

for file in meta-data user-data; do
  if ! seed_fetched "$file"; then
    echo "No successful guest GET for $seed_path/$file" >&2
  fi
done
if [ -f "$ssh_log" ]; then
  echo 'Last smoke-test SSH attempt:' >&2
  tail -10 "$ssh_log" >&2
fi
echo 'Imaging or NoCloud smoke test timed out' >&2
exit 1
