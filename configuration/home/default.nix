{ ... }:
{
  imports = [
    ./direnv.nix
    ./dotfiles
    ./theme.nix
    ./mime.nix
    ./vscodium.nix
  ];

  home.stateVersion = "24.05";

  programs.home-manager.enable = true;
}
