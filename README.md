# Offline NixOS installer

Run this command from the repository to build the ISO.

```sh
nix build 'path:.#nixosConfigurations.iso.config.system.build.isoImage' --out-link result-iso
```

The image is at `result-iso/iso/nixos-offline-x86_64.iso`. Write it as a disk image to a USB drive large enough to hold it. Building the ISO may need internet access. Installation uses the complete prebuilt NixOS and Home Manager closures from the USB, including the shared packages and laptop i3 and Neovide dotfiles.

## Install

1. Boot the USB in x86-64 UEFI mode with Secure Boot disabled.
2. On the destination disk, prepare a GPT layout with a FAT32 EFI System Partition of at least 1 GiB and an ext4 root partition. Allow at least 64 GiB for root with this package set. Create the filesystems with the labels below. Formatting a partition erases its contents. Replace the example device paths with the partitions you intend to format and check them with `lsblk -f` first.

   ```sh
   sudo mkfs.fat -F 32 -n NIXOS_EFI /dev/REPLACE_WITH_EFI_PARTITION
   sudo mkfs.ext4 -L NIXOS_ROOT /dev/REPLACE_WITH_ROOT_PARTITION
   ```

3. Mount the destination filesystems and run the offline installer. Set the password for `keive` when prompted.

   ```sh
   sudo mount /dev/disk/by-label/NIXOS_ROOT /mnt
   sudo mkdir -p /mnt/boot
   sudo mount -o umask=0077 /dev/disk/by-label/NIXOS_EFI /mnt/boot
   sudo install-offline
   ```

4. Reboot and remove the USB. If the firmware asks for a boot file, select `EFI/BOOT/BOOTX64.EFI` on the installed disk. Log in as `keive` and select i3 or Xfce.

Use the two filesystem labels only once among attached disks. The installed system uses them to find its partitions at boot. The generic initrd includes common storage drivers. Linux detects the hardware during startup, and the desktop uses stock modesetting and Mesa. Legacy BIOS, Secure Boot, disk encryption and other root filesystems require a different installed profile.

## Rebuild on the installed machine

The installer copies the portable configuration and lock file to `/etc/nixos`. The `update` shell alias runs the following command.

```sh
sudo nixos-rebuild switch --flake path:/etc/nixos#portable
```

Future rebuilds can need access to the pinned inputs and binary caches. Application-managed downloads such as Neovim's Lazy plugins and Steam games still follow their normal setup flows. The package and desktop installation itself works offline.
