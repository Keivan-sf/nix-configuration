{
  config,
  pkgs,
  pkgs25, # , spicePkgs
  heavybuildpkgs,
  ...
}:

let
  hiddify = import ./packages/hiddify/hiddify.nix { inherit pkgs; };
  webwp = pkgs.callPackage ./packages/webwp/webkitwp.nix { pkgs = pkgs; };
  godot-nvim = pkgs.callPackage ./packages/godot-nvim/default.nix { inherit pkgs25; };
  puzzletemp = pkgs.callPackage ./packages/puzzletemp/default.nix { };
  # This dependency cache uses fetcher version 3 from Nixpkgs 26.05.
  local-cmd-runner = heavybuildpkgs.callPackage ./packages/local-cmd-runner/default.nix { };
  zira-code = pkgs.callPackage ./fonts/zira-code/zira-code.nix { };
in
{
  environment.systemPackages = [
    webwp
    hiddify
    godot-nvim
    puzzletemp
    local-cmd-runner
  ];
  fonts.packages = [ zira-code ];
  # programs.spicetify = {
  #   enable = true;
  #   enabledExtensions = with spicePkgs.extensions; [ adblockify ];
  #   theme = spicePkgs.themes.catppuccin;
  #   colorScheme = "mocha";
  # };
}
