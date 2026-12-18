# Install NixOS from the offline ISO

This guide is for a clean install on a dedicated disk in an x86‑64 UEFI computer. The partitioning and formatting steps erase the selected disk. If you need to keep Windows, another operating system, or any files on that disk, stop before partitioning. That layout needs a separate plan.

## 1. Prepare the USB

Back up anything you want to keep on the destination disk and the USB stick. The current ISO is 15,568,463,872 bytes (about 14.5 GiB). A 16 GB stick works if its whole-disk capacity is at least that many bytes. Run `lsblk -b -o PATH,SIZE,TYPE,MODEL,TRAN` and check the `SIZE` of the USB’s `disk` row before writing the image. For the destination disk, allow at least 64 GiB for Linux and 1 GiB for the boot partition. An 80 GiB disk leaves room for both.

On the Linux computer that has the ISO, open **Disks**, select the USB stick by model and capacity, and choose **Restore Disk Image** from the drive menu. Select `result-iso/iso/nixos-offline-x86_64.iso` and confirm that the USB is the drive about to be overwritten. Wait for the write to finish, then eject the USB. If you need to build the file first, see the [repository build instructions](../README.md).

## 2. Boot the other computer from the USB

1. Plug in the USB and open the computer’s one-time boot menu. The startup screen or firmware settings usually show which key opens it.
2. Disable Secure Boot in the firmware settings for this image. Choose the USB entry marked **UEFI** if the menu shows two entries for the same stick.
3. Choose the default NixOS installer entry. Once the console is ready, check that it booted in UEFI mode.

   ```sh
   test -d /sys/firmware/efi && echo "Booted in UEFI mode"
   ```

If you see no message, reboot and choose the UEFI entry before proceeding.

## 3. Identify the destination disk

List the disks with their device paths, sizes, models and filesystem labels.

```sh
lsblk -o NAME,PATH,SIZE,TYPE,MODEL,TRAN,FSTYPE,LABEL,MOUNTPOINTS
```

A row with `TYPE` of `disk` represents a whole drive. Indented rows with `TYPE` of `part` are partitions on that drive. For example, an internal NVMe disk might be `/dev/nvme0n1`, with partitions `/dev/nvme0n1p1` and `/dev/nvme0n1p2`. A SATA disk might be `/dev/sda`, with partitions `/dev/sda1` and `/dev/sda2`.

Find the **internal destination disk** by matching its model and capacity to the drive you intend to erase. The installer USB often has `usb` in the `TRAN` column and `NIXOS_OFFLINE` in the `LABEL` column on one of its rows. Device names depend on the machine and can change between boots. If you cannot confidently distinguish the USB from the destination disk, stop here.

## 4. Create two partitions

A **partition table** records how the disk is divided. This install uses GPT, the standard layout for UEFI. Each **partition** is a region of the disk that will get its own filesystem in the next step. [NixOS manual on UEFI partitioning](https://nixos.org/manual/nixos/stable/#sec-installation-manual-partitioning)

| Partition | Size | Filesystem | Filesystem label | Where it is used |
| --- | --- | --- | --- | --- |
| 1. EFI System Partition (ESP) | 1 GiB | FAT32 | `NIXOS_EFI` | `/boot`, where the firmware finds the bootloader |
| 2. Root | Rest of the disk | ext4 | `NIXOS_ROOT` | `/`, where NixOS, your packages, and `/home` live |

Replace the placeholder in the first line with the verified **whole-disk** path from step 3. For example, the path for an NVMe disk could be `/dev/nvme0n1`. Run both lines in the installer terminal.

```sh
disk=/dev/REPLACE_WITH_DESTINATION_DISK
lsblk -o PATH,SIZE,TYPE,MODEL,TRAN,LABEL,MOUNTPOINTS "$disk"
```

**The next command replaces the partition table and makes the old partitions inaccessible.** Check the disk model and size once more, and confirm any partitions shown under it are unmounted. Proceed only when the entire selected disk can be erased.

```sh
sudo parted --script "$disk" -- \
  mklabel gpt \
  mkpart ESP fat32 1MiB 1025MiB \
  set 1 esp on \
  mkpart ROOT ext4 1025MiB 100%
```

`mklabel gpt` creates the partition table. The first `mkpart` reserves 1 GiB for the ESP. `set 1 esp on` marks it as an EFI System Partition, and the final `mkpart` gives the remaining space to Linux.

Check the result and read the actual paths of partitions 1 and 2.

```sh
sudo udevadm settle
sudo parted "$disk" unit MiB print
lsblk -o PATH,SIZE,TYPE,PARTLABEL "$disk"
```

Look for partition 1 named `ESP` with the `esp` flag, and partition 2 named `ROOT`. If either is missing, stop and check the previous command and its output.

## 5. Format the partitions and set the labels

Replace both placeholders below with the **partition** paths you just checked. For example, on `/dev/nvme0n1` they would be `/dev/nvme0n1p1` and `/dev/nvme0n1p2`. On `/dev/sda` they would be `/dev/sda1` and `/dev/sda2`.

```sh
efi=/dev/REPLACE_WITH_PARTITION_1
root=/dev/REPLACE_WITH_PARTITION_2
lsblk -o PATH,SIZE,TYPE,PARTLABEL "$efi" "$root"
```

**Formatting erases the contents of each specified partition.** Confirm that `efi` is the 1 GiB partition and `root` is the large partition on the destination disk. Then run the format commands.

```sh
sudo mkfs.fat -F 32 -n NIXOS_EFI "$efi"
sudo mkfs.ext4 -L NIXOS_ROOT "$root"
sudo udevadm settle
lsblk -f "$disk"
```

The `LABEL` column should show `NIXOS_EFI` on the `vfat` filesystem and `NIXOS_ROOT` on the `ext4` filesystem. The installed system uses these exact labels to find its partitions at boot, regardless of which device names the computer assigns. Check `lsblk -f` for duplicate labels if any other disks are attached.

## 6. Mount and install

Mounting makes a filesystem accessible at a directory. During installation, `/mnt` represents the future system’s `/`. Mount the root partition first so that the `boot` directory you create lives on the destination disk.

```sh
sudo mount /dev/disk/by-label/NIXOS_ROOT /mnt
sudo mkdir -p /mnt/boot
sudo mount -o umask=0077 /dev/disk/by-label/NIXOS_EFI /mnt/boot
```

Verify that `/mnt` shows the ext4 partition and `/mnt/boot` shows the FAT32 partition. Compare the `SOURCE` values to the partition paths from step 5.

```sh
findmnt --mountpoint /mnt
findmnt --mountpoint /mnt/boot
df -h /mnt /mnt/boot
```

Once both mounts match, run the installer in the terminal.

```sh
sudo install-offline
```

The installer copies the prebuilt system and packages from the USB, so the copy can take a while and works without internet. At the end, enter and confirm a password for `keive`. Password input stays hidden while you type. Wait for the password confirmation and the shell prompt to return.

## 7. Start the installed system

1. Run `sudo poweroff` and wait for the computer to shut down.
2. Remove the USB and turn the computer back on. Select the destination disk in the UEFI boot menu if needed. If the firmware offers **Boot from EFI file**, choose `EFI/BOOT/BOOTX64.EFI` on the destination disk’s EFI partition.
3. Log in as `keive` with the password you just set. Choose i3 or Xfce at the login screen. The system uses generic storage and graphics support, detects hardware at boot, and applies the laptop dotfiles.

## If something goes wrong

- **A label or mount is missing.** Use `lsblk -f` to check the filesystem type and exact label, and use `findmnt --mountpoint /mnt` and `findmnt --mountpoint /mnt/boot` to check the mount points. Resolve any duplicates before mounting by label.
- **The installer reports too little space.** Check `df -h /mnt /mnt/boot` and confirm that the mounted partitions are the ones you prepared. The current system uses about 46 GiB for the package closure alone.
- **The system returns to the USB installer.** Remove the USB and explicitly select the installed disk or its EFI boot file.
- **You need to retry after an interrupted install.** Boot the USB in UEFI mode and start at step 6 with the existing partitions. The installer can reuse files that were already copied and will prompt for the password again.
