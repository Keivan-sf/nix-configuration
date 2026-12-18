# Offline NixOS installer

Run this command from the repository to build the ISO.

```sh
nix build 'path:.#nixosConfigurations.iso.config.system.build.isoImage' --out-link result-iso
```

The image is at `result-iso/iso/nixos-offline-x86_64.iso`. Write it as a disk image to a USB drive large enough to hold it. Building the ISO may need internet access. Installation uses the complete prebuilt NixOS and Home Manager closures from the USB, including the shared packages and laptop i3 and Neovide dotfiles.

## Install

Follow the [step-by-step offline installation guide](docs/install-iso.md) to prepare the USB, identify and partition the destination disk, and boot the installed system.

## Rebuild on the installed machine

The installer copies the portable configuration and lock file to `/etc/nixos`. The `update` shell alias runs the following command.

```sh
sudo nixos-rebuild switch --flake path:/etc/nixos#portable
```

Future rebuilds can need access to the pinned inputs and binary caches. Application-managed downloads such as Neovim's Lazy plugins and Steam games still follow their normal setup flows. The package and desktop installation itself works offline.
