{
  pkgs,
  lib,
  username,
  ...
}:
{
  services.flatpak = {
    enable = true;

    remotes = [
      {
        name = "flathub";
        location = "https://flathub.org/repo/flathub.flatpakrepo";
      }
    ];

    packages = [
      "org.gnome.dspy"
      "re.sonny.Workbench"
      "com.collaboraoffice.Office"
    ];

    update.onActivation = true;
  };

  services.fwupd.enable = true;

  programs.appimage.enable = true;

  programs.nix-ld.enable = true;

  # Git config
  programs.git = {
    enable = true;
    config = {
      user.name = lib.mkDefault "ezratweaver";
      user.email = lib.mkDefault "${username}@gmail.com";
      push.autoSetupRemote = true;
      pull.rebase = true;
      diff.external = "difft";
      core.pager = "delta";
      interactive.diffFilter = "delta --color-only";
      delta.navigate = true;
    };
  };

  environment.systemPackages = with pkgs; [
    # Dev tools
    git
    difftastic
    delta
    vim
    unstable.neovim
    nodejs
    (python313.withPackages (
      ps: with ps; [
        beautifulsoup4
        requests
      ]
    ))
    bun
    go
    tree-sitter
    gh
    gcc
    gnumake
    pnpm
    luarocks
    cargo
    openssl
    clang
    ffmpeg-full
    android-tools

    # Formatters
    prettierd
    black
    nixfmt
    stylua

    # Lsps
    lua-language-server # The executable mason provides is not compatible with nixos
    blueprint-compiler # Include the blueprint LSP for gtk .blp files
    clang-tools
    nil # Nix language server
    gopls # Go language server

    # Desktop apps
    claude-desktop
    codex-desktop
    llm-agents.t3code-desktop
    figma-linux
    nur.repos.lmdevv.paper-design
    dbeaver-bin
    discord
    signal-desktop
    obsidian
    vlc
    spotify
    bitwarden-desktop
    llm-agents.antigravity-hub
    onlyoffice-desktopeditors
    libreoffice
    postman
    blender
    freecad
    obs-studio
    jetbrains.datagrip
    shotcut
    popsicle # usb distro writer
    tomato-c
    sniffnet
    gnome-calendar
    marktext # simple markdown editor
    element-desktop
    qbittorrent
    rapidraw # adobe lightroom alternative
    krita # good photoshop alternative

    # Tor
    tor
    tor-browser

    # Terminal utilities
    fzf
    ripgrep
    fd
    zoxide
    eza
    llm-agents.claude-code
    llm-agents.antigravity-cli
    opencode
    gemini-cli
    code-cursor
    codex
    tree
    unzip
    wget
    jq
    bat # Cat with syntax hilighting
    xclip # For nvim copy to clipboard
    railway
    nix-search
    ngrok
    postgresql
    visidata
    p7zip
    unrar
    file-roller
    fastfetch

    # system monitoring utils
    inxi
    powertop
    btop
    motrix
  ];

}
