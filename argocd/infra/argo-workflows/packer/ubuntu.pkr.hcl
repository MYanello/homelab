# Packer produces a disk image by booting a real VM, running the Ubuntu
# installer inside it, and keeping the disk the installer wrote. There is no
# bind mount or chroot; the result is exactly what a bare-metal machine would
# end up with after installing from the same ISO.

packer {
  required_version = "= 1.14.2"
  required_plugins {
    qemu = {
      version = "= 1.1.8"
      source  = "github.com/hashicorp/qemu"
    }
  }
}

source "qemu" "ubuntu" {
  # Packer verifies the SHA-256 before boot
  iso_url           = "https://releases.ubuntu.com/26.04/ubuntu-26.04.1-live-server-amd64.iso"
  iso_checksum      = "sha256:cc8a95cde20f6ced61a322420de00f10cc3c90ced545daa46cb9c1a117f1d927"

  # KVM hands QEMU the host CPU and the /dev/kvm device, which turns a
  # twenty-minute software-emulated install into a few minutes. The pod must
  # request the KVM device for this to work.
  accelerator       = "kvm"
  cpu_model         = "host"
  cpus              = 2
  memory            = 4096

  # Nothing to draw inside a container.
  headless          = true

  # q35 is the modern emulated chipset and what the UEFI firmware below
  # expects. The default would be the 1996-era i440fx.
  machine_type      = "q35"

  # firmware = "efi" boots the VM with OVMF (UEFI) instead of the legacy BIOS.
  # This matters more than it looks: the installer installs the bootloader
  # matching the firmware it was booted with. Booted as legacy, it writes a
  # BIOS bootloader and an MBR disk, which a UEFI machine cannot start. Booted
  # as UEFI, it writes a GPT disk with an EFI System Partition and Ubuntu's
  # signed shim, which boots on every modern server.
  firmware          = "efi"

  # OVMF is two files. The code file is the firmware itself and is mapped
  # read-only. The vars file holds per-VM boot state and the firmware writes to
  # it. Both come from Debian's ovmf-generic package inside the pinned build
  # image.
  #
  # The secboot variants next to these are not usable: they need SMM, which
  # this builder has no option to enable. They are also unnecessary, because
  # the installer puts the signed shim on the disk regardless.
  efi_firmware_code = "/usr/share/OVMF/OVMF_CODE_4M.fd"
  efi_firmware_vars = "/usr/share/OVMF/OVMF_VARS_4M.fd"

  # Virtual capacity of the disk the installer sees.
  disk_size         = "32G"

  # virtio is the paravirtualised block device. It is faster than emulating a
  # SATA controller and its driver is present in both the installer and a stock
  # Ubuntu kernel.
  disk_interface    = "virtio"

  # qcow2 is a sparse, copy-on-write container: only sectors that were written
  # take space, so a 32G disk becomes a file of a few gigabytes. Converting it
  # to raw is what actually gives you the disk.
  format            = "qcow2"
  vm_name           = "ubuntu-26.04-amd64.qcow2"

  # Where Packer writes the result inside the build container. The workflow
  # mounts /work as a scratch volume and uploads from there.
  output_directory  = "/work/image"

  # Packer normally logs into the VM over SSH to run provisioner steps. This
  # build provisions through the installer's own autoinstall instead, so there
  # is nothing to log into and no communicator is configured.
  communicator      = "none"

  # autoinstall powers the VM off when it finishes. This is the ceiling Packer
  # waits for that poweroff before calling the build failed.
  shutdown_timeout  = "60m"

  # A second CD-ROM, labelled cidata, carrying meta-data and user-data. This is
  # the NoCloud datasource: the installer scans attached media for a volume
  # with that label and reads the autoinstall config from it. It is how the
  # install becomes unattended.
  cd_label          = "cidata"
  cd_content        = {
    # The instance id only has to be stable for this machine.
    "meta-data" = "instance-id: ubuntu-installer\n"
    "user-data" = file("${path.root}/user-data")
  }

  # GRUB from the ISO needs a moment before it accepts keystrokes.
  boot_wait    = "15s"

  # Keystrokes typed into the VM console, in order.
  #   c            opens the GRUB command line
  #   linux ...    loads the installer kernel with `autoinstall` (read the
  #                config on the cidata CD) and ds=nocloud (look for that
  #                config on local media rather than a network server)
  #   initrd ...   loads the installer initramfs
  #   boot         starts the install
  # <wait> and <enter> are Packer's synthetic keystrokes, not literal text.
  boot_command = [
    "c<wait>",
    "linux /casper/vmlinuz autoinstall ds=nocloud ---<enter><wait>",
    "initrd /casper/initrd<enter><wait>",
    "boot<enter>"
  ]

  vnc_port_min = 5900
  vnc_port_max = 5900
}

build {
  sources = ["source.qemu.ubuntu"]
}
