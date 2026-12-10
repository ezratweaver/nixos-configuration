{ pkgs, username, ... }:

{
  # Enable Adwaita Bluetooth daemon
  services.adw-bluetooth-git.enable = true;

  services.upower.enable = true;

  # Enable touchpad
  services.libinput.enable = true;

  # Desktop environment
  programs.hyprland.enable = true;
  programs.hyprland.portalPackage = pkgs.xdg-desktop-portal-hyprland;
  programs.gpu-screen-recorder.enable = true;

  # Greeter
  services.greetd = {
    enable = true;
    # tuigreet = TUI greeter in the console
    settings.default_session = {
      command = "${pkgs.tuigreet}/bin/tuigreet --time --cmd start-hyprland --user-menu";
      user = "greeter";
    };
  };

  security.pam.services.greetd.enableGnomeKeyring = true;
  services.gnome.gnome-keyring.enable = true;

  # XDG portals
  xdg.portal.enable = true;
  xdg.portal.extraPortals = [
    pkgs.xdg-desktop-portal-gtk
  ];

  # Cursor theme configuration
  environment.sessionVariables = {
    XCURSOR_SIZE = "20";
    HYPRCURSOR_SIZE = "20";
    XCURSOR_THEME = "Bibata-Modern-Classic";
    HYPRCURSOR_THEME = "Bibata-Modern-Classic";
  };

  environment.systemPackages = with pkgs; [
    # Hyprland desktop apps
    kitty # terminal
    walker # application launcher, clipboard history, emoji picker
    elephant # data provider backend for walker
    waybar # status bar
    hyprpaper # wallpaper
    nautilus # file manager
    eww # widgets
    loupe # image viewer
    celluloid # video viewer
    pinta # image editor
    gpu-screen-recorder-gtk # video recording
    grim # screenshots
    slurp # screenshot region selection
    libnotify # notify-send for the screenshot bind
    hyprpolkitagent # authentication agent
    swaynotificationcenter # notifications
    swayosd # brightness/volume notifications
    hyprlock # screen lock
    hypridle # idle management
    hyprpicker # color picker
    nwg-displays # display settings

    # System utilities for Hyprland
    brightnessctl
    pamixer
    pwvucontrol
    playerctl
    networkmanagerapplet
    nmgui

    poweralertd # Battery notifications

    libadwaita

    # Wayland clipboard utilities
    wl-clipboard

    # Theme stuff
    bibata-cursors
    font-awesome

    gnome-calculator

    gvfs # for mounting mtp and usb, needed for nautalis auto mounting

    # Disk utilities
    udisks
    gnome-disk-utility
    baobab
  ];

  # Permissions for usb and mtp
  security.polkit.enable = true;
  services.udisks2.enable = true;
  services.gvfs.enable = true;

  users.users.${username}.extraGroups = [ "plugdev" ];

  # Force Electron apps (VSCode, Discord, Obsidian) to use Wayland natively
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}
