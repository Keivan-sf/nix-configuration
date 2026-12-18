{
  pkgs,
  lib,
  modulesPath,
  installedSystem,
  ...
}:
let
  # Copy only the files needed to rebuild the installed portable configuration.
  configurationSource = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./flake.nix
      ./flake.lock
      ./conf-base.nix
      ./conf-iso.nix
      ./conf-portable.nix
      ./home-base.nix
      ./home-laptop-dotfiles.nix
      ./lib/xdg.nix
      ./pkgs
      ./scripts/install-offline.sh
      (lib.fileset.difference ./dotfiles (lib.fileset.maybeMissing ./dotfiles/nginx/ssl))
    ];
  };
  installer = pkgs.writeShellApplication {
    name = "install-offline";
    runtimeInputs = with pkgs; [
      coreutils
      nix
      nixos-install
      nixos-enter
      util-linux
    ];
    text = ''
      installed_system=${installedSystem}
      configuration_source=${configurationSource}
      ${builtins.readFile ./scripts/install-offline.sh}
    '';
  };
in
{
  imports = [ (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix") ];
  nixpkgs.hostPlatform = "x86_64-linux";
  image.baseName = lib.mkForce "nixos-offline-x86_64";
  isoImage.volumeID = "NIXOS_OFFLINE";
  isoImage.squashfsCompression = "zstd -Xcompression-level 6";
  isoImage.storeContents = [ installedSystem ];
  environment.systemPackages = [ installer ];
}
