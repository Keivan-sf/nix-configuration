{ ... }:
{
  imports = [ ./home-base.nix ];
  xdg.configFile."i3/config".source = ./dotfiles/i3/laptop;
  xdg.configFile."neovide/config.toml".source = ./dotfiles/neovide/config-laptop.toml;
}
