## Restore

Decrypt to the spool first. `qmrestore` decides the archive format from the filename, which has to match `vzdump-qemu-<vmid>-<date>.vma.zst`; any other name fails with `couldn't determine archive info`.

```
gpg --batch --quiet --no-symkey-cache --passphrase-file /root/.backup-key \
    -d /mnt/pve/windows-backblaze/dump/vzdump-qemu-105-2026-12-15.vma.zst.gpg \
    > /mnt/pve/truenas/dump-enc/vzdump-qemu-105-2026_12_15-00_00_00.vma.zst
qmrestore /mnt/pve/truenas/dump-enc/vzdump-qemu-105-2026_12_15-00_00_00.vma.zst 900 --storage local-lvm
```
