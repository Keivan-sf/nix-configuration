{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [ ./conf-base.nix ];
  nixpkgs.hostPlatform = "x86_64-linux";

  hardware.enableAllHardware = true;
  hardware.cpu.intel.updateMicrocode = true;
  hardware.cpu.amd.updateMicrocode = true;
  hardware.graphics.enable = true;
  services.xserver.videoDrivers = [
    "modesetting"
    "fbdev"
  ];

  # Filesystem labels let every install use the same prebuilt initrd.
  fileSystems."/" = {
    device = "/dev/disk/by-label/NIXOS_ROOT";
    fsType = "ext4";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/NIXOS_EFI";
    fsType = "vfat";
    options = [ "umask=0077" ];
  };

  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 5;
  };
  boot.loader.efi.canTouchEfiVariables = false;

  home-manager.users.keive = {
    imports = [ ./home-laptop-dotfiles.nix ];
    programs.zsh.shellAliases.update = "sudo nixos-rebuild switch --flake path:/etc/nixos#portable";
  };

  # Generate each installation's localhost key locally instead of shipping one in the ISO.
  environment.etc.genssl.enable = false;
  services.nginx.virtualHosts.localhost = {
    sslCertificate = lib.mkForce "/var/lib/nginx-localhost-tls/localhost.pem";
    sslCertificateKey = lib.mkForce "/var/lib/nginx-localhost-tls/localhost-key.pem";
  };
  systemd.services.nginx-localhost-tls = {
    requiredBy = [ "nginx.service" ];
    before = [ "nginx.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      StateDirectory = "nginx-localhost-tls";
      StateDirectoryMode = "0750";
      Group = config.services.nginx.group;
      UMask = "0077";
    };
    script = ''
      cd "$STATE_DIRECTORY"
      if [ ! -s localhost.pem ] || [ ! -s localhost-key.pem ]; then
        ${lib.getExe pkgs.openssl} req -x509 -newkey rsa:2048 -nodes -days 3650 \
          -subj /CN=localhost -addext subjectAltName=DNS:localhost \
          -keyout localhost-key.pem.new -out localhost.pem.new
        chmod 0640 localhost.pem.new localhost-key.pem.new
        mv localhost-key.pem.new localhost-key.pem
        mv localhost.pem.new localhost.pem
      fi
    '';
  };
}
