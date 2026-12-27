{
  description = "Nixos config flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    heavybuildpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs2605.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs25.url = "github:NixOS/nixpkgs/nixos-25.11";
    nixpkgs2505.url = "github:NixOS/nixpkgs/nixos-25.05";
    nixpkgs24.url = "github:NixOS/nixpkgs/nixos-24.11";
    nixpkgs23.url = "github:NixOS/nixpkgs/nixos-23.11";
    unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixvim.url = "github:nix-community/nixvim";
    # spicetify-nix.url = "github:Gerg-L/spicetify-nix";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    {
      nixosConfigurations =
        let
          system = "x86_64-linux";
          specialArgs = inputs // {
            # unstable = inputs.unstable.legacyPackages.${system};
            unstable = import inputs.unstable {
              inherit system;
              config.allowUnfree = true;
            };
            pkgs2605 = inputs.nixpkgs2605.legacyPackages.${system};
            pkgs25 = inputs.nixpkgs25.legacyPackages.${system};
            pkgs2505 = inputs.nixpkgs2505.legacyPackages.${system};
            pkgs24 = inputs.nixpkgs24.legacyPackages.${system};
            pkgs23 = inputs.nixpkgs23.legacyPackages.${system};
            heavybuildpkgs = import inputs.heavybuildpkgs {
              inherit system;
              config.allowUnfree = true;
            };
            # spicePkgs = inputs.spicetify-nix.legacyPackages.${system};
            #secrets = import /etc/secrets.nix;
          };
        in
        rec {
          pc = nixpkgs.lib.nixosSystem {
            specialArgs = specialArgs;
            modules = [
              ./conf-pc.nix
              inputs.home-manager.nixosModules.default
              inputs.sops-nix.nixosModules.sops
              # inputs.spicetify-nix.nixosModules.spicetify
            ];
          };

          laptop = nixpkgs.lib.nixosSystem {
            specialArgs = specialArgs;
            modules = [
              ./conf-laptop.nix
              inputs.home-manager.nixosModules.default
              inputs.sops-nix.nixosModules.sops
              # inputs.spicetify-nix.nixosModules.spicetify
            ];
          };

          portable = nixpkgs.lib.nixosSystem {
            inherit specialArgs;
            modules = [
              ./conf-portable.nix
              inputs.home-manager.nixosModules.default
            ];
          };

          iso = nixpkgs.lib.nixosSystem {
            specialArgs = {
              installedSystem = portable.config.system.build.toplevel;
            };
            modules = [ ./conf-iso.nix ];
          };
        };
    };
}
