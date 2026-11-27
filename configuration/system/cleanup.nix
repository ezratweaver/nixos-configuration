{ username, ... }:

{
  programs.nh = {
    enable = true;
    flake = "/home/${username}/nixos-configuration";

    clean = {
      enable = true;
      dates = "weekly";
      extraArgs = "--keep-since 14d";
    };
  };

  nix.settings.auto-optimise-store = true;
  boot.loader.systemd-boot.configurationLimit = 5;
}
