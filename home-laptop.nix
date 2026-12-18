{ pkgs, ... }: {
  imports = [ ./home-laptop-dotfiles.nix ];
  programs.zsh.shellAliases.update =
    "sudo nixos-rebuild switch --impure --flake .#laptop";
  programs.zsh.shellAliases.pupdate = let
    pupdatebin = pkgs.writeScriptBin "pupdate" ''
      SYSTEM_NAME='laptop'
       ${builtins.readFile ./scripts/pupdate.sh}'';
  in "${pupdatebin}/bin/pupdate";
}
