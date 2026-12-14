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
  iso_url           = "https://releases.ubuntu.com/26.04/ubuntu-26.04.1-live-server-amd64.iso"
  iso_checksum      = "sha256:cc8a95cde20f6ced61a322420de00f10cc3c90ced545daa46cb9c1a117f1d927"
  accelerator       = "kvm"
  cpu_model         = "host"
  cpus              = 2
  memory            = 4096
  headless          = true
  machine_type      = "q35"
  firmware          = "efi"
  efi_firmware_code = "/usr/share/OVMF/OVMF_CODE_4M.fd"
  efi_firmware_vars = "/usr/share/OVMF/OVMF_VARS_4M.fd"
  disk_size         = "32G"
  disk_interface    = "virtio"
  format            = "qcow2"
  vm_name           = "ubuntu-26.04-amd64.qcow2"
  output_directory  = "/work/image"
  communicator      = "none"
  shutdown_timeout  = "60m"
  cd_label          = "cidata"
  cd_content        = {
    "meta-data" = "instance-id: ubuntu-installer\n"
    "user-data" = file("${path.root}/user-data")
  }
  boot_wait    = "5s"
  boot_command = [
    "c<wait>",
    "linux /casper/vmlinuz autoinstall ds=nocloud ---<enter><wait>",
    "initrd /casper/initrd<enter><wait>",
    "boot<enter>"
  ]
}

build {
  sources = ["source.qemu.ubuntu"]
}
