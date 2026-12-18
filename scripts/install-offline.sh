fail() {
  printf '%s\n' "$*" >&2
  exit 1
}

[[ $EUID -eq 0 ]] || fail "Run sudo install-offline."
[[ -t 0 ]] || fail "Run install-offline in a terminal to set the keive password."
[[ -d /sys/firmware/efi ]] || fail "Boot the installer in UEFI mode."

target=/mnt

check_mount() {
  local mountpoint=$1 label=$2 fstype=$3 device mounted_device
  device=$(readlink -e "/dev/disk/by-label/$label") ||
    fail "Could not find a partition labeled $label."
  mounted_device=$(findmnt -rn -o MAJ:MIN --mountpoint "$mountpoint" --types "$fstype") ||
    fail "Mount the $fstype partition labeled $label at $mountpoint."
  [[ $(lsblk -dnro MAJ:MIN "$device") == "$mounted_device" ]] ||
    fail "$mountpoint must be mounted from the partition labeled $label."
}

check_mount "$target" NIXOS_ROOT ext4
check_mount "$target/boot" NIXOS_EFI vfat

# Copy and register the entire runtime closure before installing the bootloader.
nix --extra-experimental-features nix-command copy --offline --no-check-sigs \
  --to "$target" "$installed_system"
nixos-install --root "$target" --system "$installed_system" \
  --option substitute false --no-channel-copy --no-root-passwd

if [[ ! -e "$target/etc/nixos/flake.nix" ]]; then
  install -d -m 0755 "$target/etc/nixos"
  cp -rT --update=none "$configuration_source" "$target/etc/nixos"
  chmod -R u+w "$target/etc/nixos"
fi

printf '%s\n' "Set the password for keive."
nixos-enter --root "$target" -c 'passwd keive'
