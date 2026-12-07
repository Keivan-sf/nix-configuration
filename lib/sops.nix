{ lib, pkgs, ... }: {
  sops = {
    defaultSopsFile = ../secrets/secrets.yaml;
    defaultSopsFormat = "yaml";

    age.keyFile = "/var/lib/sops-nix/key.txt";

    secrets = {
      remote-server-address = { };
    };
  };
}
