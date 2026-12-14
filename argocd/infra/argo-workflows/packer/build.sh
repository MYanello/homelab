set -eu
cd /work

ovmf_code=/usr/share/OVMF/OVMF_CODE_4M.fd
ovmf_vars=/usr/share/OVMF/OVMF_VARS_4M.fd
for f in "$ovmf_code" "$ovmf_vars"; do
  [ -f "$f" ] || { echo "missing OVMF firmware: $f" >&2; exit 1; }
done

curl --fail --silent --show-error --location --retry 3 -o packer.zip https://releases.hashicorp.com/packer/1.14.2/packer_1.14.2_linux_amd64.zip
echo 'cfefdea4ac580eba7b254ef34d25b756d4961741004e3e701a1476594d13e64a  packer.zip' | sha256sum -c -
unzip -q packer.zip packer
./packer init /config
./packer validate /config
./packer build -color=false /config

name=ubuntu-26.04-amd64.qcow2
qemu-img check -f qcow2 "image/$name"
cp "$ovmf_vars" /work/OVMF_VARS_test.fd
qemu-system-x86_64 -enable-kvm -cpu host -smp 2 -m 2048 -machine q35 \
  -drive if=pflash,format=raw,readonly=on,file="$ovmf_code" \
  -drive if=pflash,format=raw,file=/work/OVMF_VARS_test.fd \
  -display none -monitor none -serial file:/work/serial.log -nic none \
  -drive "file=image/$name,format=qcow2,if=virtio,snapshot=on" &
guest=$!
trap 'kill "$guest" 2>/dev/null || true; wait "$guest" 2>/dev/null || true' EXIT
for attempt in $(seq 1 180); do
  if grep -aq 'login:' /work/serial.log; then
    mkdir /work/publish
    mv "image/$name" /work/publish/
    cd /work/publish
    sha256sum "$name" > SHA256SUMS
    exit 0
  fi
  kill -0 "$guest" || exit 1
  sleep 2
done
echo 'Installed disk did not reach its serial login prompt' >&2
exit 1
