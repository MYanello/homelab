# Entrypoint of the build container. The Argo workflow mounts the Packer
# template and user-data as a ConfigMap on /config, gives this script the
# scratch volume /work, and passes through /dev/kvm from the node.

set -eu
cd /work

# OVMF is the UEFI firmware image the VM boots from instead of a legacy BIOS.
# It comes from Debian's ovmf-generic package inside the pinned container
# image. Checking up front means a missing or moved firmware file fails in a
# second, not twenty minutes into an install.
ovmf_code=/usr/share/OVMF/OVMF_CODE_4M.fd
ovmf_vars=/usr/share/OVMF/OVMF_VARS_4M.fd
for f in "$ovmf_code" "$ovmf_vars"; do
  [ -f "$f" ] || { echo "missing OVMF firmware: $f" >&2; exit 1; }
done

# Packer is a single static binary; the container has QEMU but not Packer.
curl --fail --silent --show-error --location --retry 3 -o packer.zip https://releases.hashicorp.com/packer/1.14.2/packer_1.14.2_linux_amd64.zip
echo 'cfefdea4ac580eba7b254ef34d25b756d4961741004e3e701a1476594d13e64a  packer.zip' | sha256sum -c -
unzip -q packer.zip packer

# init downloads the qemu plugin pinned in ubuntu.pkr.hcl.
# validate parses the template and catches typos before any VM boots.
# build boots the installer VM, waits for autoinstall to power it off, and
# leaves the resulting disk in /work/image.
./packer init /config
./packer validate /config
./packer build -color=false /config

apt-get update -qq
apt-get install -y -qq --no-install-recommends cpio busybox-static openssh-client
sh /config/build-imaging-initrd.sh

name=ubuntu-26.04-amd64.qcow2

# Reads the qcow2 metadata and every cluster checksum, and exits non-zero if
# the file is truncated or corrupt. Cheap insurance before shipping it.
qemu-img check -f qcow2 "image/$name"

# Packer succeeding only proves the installer finished, not that the disk
# boots. The rest of this script boots the produced image once and looks for a
# login prompt, which is the actual test.

# OVMF writes its boot state into the variable store, so the VM needs a
# writable copy. The code file stays read-only and is shared.
cp "$ovmf_vars" /work/OVMF_VARS_test.fd

# -enable-kvm with -cpu host: run at native speed.
# -machine q35: the chipset OVMF expects.
# two pflash drives: firmware code (read-only, unit 0) and variables (unit 1).
# -display none -monitor none: headless, nothing to draw.
# -serial file: the guest's ttyS0 goes to a log we can grep. user-data enables
#   serial-getty@ttyS0 in the installed system for exactly this.
# -nic none: no network, so the boot cannot depend on one.
# -snapshot=on: writes are discarded, the qcow2 under test is left untouched.
qemu-system-x86_64 -enable-kvm -cpu host -smp 2 -m 2048 -machine q35 \
  -drive if=pflash,format=raw,readonly=on,file="$ovmf_code" \
  -drive if=pflash,format=raw,file=/work/OVMF_VARS_test.fd \
  -display none -monitor none -serial file:/work/serial.log -nic none \
  -drive "file=image/$name,format=qcow2,if=virtio,snapshot=on" &
guest=$!

# Always reap the VM, including on the error exits below. Otherwise the script
# leaves QEMU running and the pod never terminates cleanly.
trap 'kill "$guest" 2>/dev/null || true; wait "$guest" 2>/dev/null || true' EXIT

# Poll for up to six minutes (180 x 2s). A UEFI disk with no bootloader never
# prints anything, so this is also how a BIOS-installed image gets caught.
# kill -0 fails once QEMU has died, which short-circuits a crash instead of
# waiting out the full loop.
for attempt in $(seq 1 180); do
  if grep -aq 'login:' /work/serial.log; then
    # Publish into the directory the workflow's artifact output points at, and
    # write the checksum the downloader will verify against.
    mkdir -p /work/publish
    mv "image/$name" /work/publish/
    cd /work/publish
    kill "$guest" 2>/dev/null || true
    wait "$guest" 2>/dev/null || true
    trap - EXIT
    sha256sum "$name" ubuntu-vmlinuz ubuntu-imaging-initrd > /work/SHA256SUMS
    if ! sh /config/test-imaging.sh; then
      [ ! -f /work/imaging-test.log ] || tail -100 /work/imaging-test.log
      [ ! -f /work/http.log ] || tail -30 /work/http.log
      exit 1
    fi
    mv /work/SHA256SUMS /work/publish/SHA256SUMS
    printf '%s\n' verified > /work/publish/VERIFIED
    exit 0
  fi
  kill -0 "$guest" || exit 1
  sleep 2
done
echo 'Installed disk did not reach its serial login prompt' >&2
exit 1
