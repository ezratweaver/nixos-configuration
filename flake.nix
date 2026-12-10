{
  description = "Ezra's NixOS configuration";

  inputs = {
    # Nixpkgs channels
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-2605.url = "github:NixOS/nixpkgs/nixos-26.05";

    # Home Manager
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs-2605";
    };

    # NixOS Hardware
    nixos-hardware.url = "github:nixos/nixos-hardware";

    adw-bluetooth-git.url = "github:ezratweaver/adw-bluetooth/develop";
    llm-agents.url = "github:numtide/llm-agents.nix";
    codex-desktop-linux.url = "github:ilysenko/codex-desktop-linux";

    # Nix User Repository
    nur.url = "github:nix-community/NUR";

    # Nix Flatpak
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs-2605";
    };

  };

  outputs =
    inputs@{
      ...
    }:
    let
      system = "x86_64-linux";
      defaultNixpkgs = inputs.nixpkgs-2605;
      username = "ezratweaver";
      allowUnfree = true;
      systemPath = ./configuration/system;
      homePath = ./configuration/home;

      # Common overlays
      overlays = [
        # Add NUR Packages
        inputs.nur.overlays.default

        (_: _: {
          claude-desktop = inputs.llm-agents.packages.${system}.claude-desktop.override {
            commandLineArgs = "--password-store=gnome-libsecret";
          };
          codex-desktop = inputs.codex-desktop-linux.packages.${system}.default;
          llm-agents = inputs.llm-agents.packages.${system};

          # Expose unstable packages
          unstable = import inputs.nixpkgs-unstable {
            system = system;
            config.allowUnfree = allowUnfree;
          };

          stable = import inputs.nixpkgs-2605 {
            system = system;
            config.allowUnfree = allowUnfree;
          };

        })
      ];

      homeManagerConfig = {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.backupFileExtension = "backup";
        home-manager.extraSpecialArgs = {
          username = username;
        };
        home-manager.users.${username} = import homePath;
      };

      nixpkgsConfig = {
        nixpkgs.hostPlatform = system;
        nixpkgs.config.allowUnfree = allowUnfree;
        nixpkgs.overlays = overlays;
        nix.settings.experimental-features = [
          "nix-command"
          "flakes"
        ];

        # Hide the "Git tree is dirty" warning on each rebuild while editing the config.
        nix.settings.warn-dirty = false;

        # Binary cache for llm-agents.nix (claude-desktop is a ~174 MB app).
        nix.settings.extra-substituters = [ "https://cache.numtide.com" ];
        nix.settings.extra-trusted-public-keys = [
          "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        ];
      };

      defaultModules = [
        systemPath
        inputs.home-manager.nixosModules.home-manager
        inputs.nix-flatpak.nixosModules.nix-flatpak
        inputs.adw-bluetooth-git.nixosModules.default
        inputs.nix-index-database.nixosModules.nix-index
        homeManagerConfig
        nixpkgsConfig
      ];

      # System builder helper
      mkNixosSystem =
        {
          modules,
        }:
        defaultNixpkgs.lib.nixosSystem {
          specialArgs = {
            username = username;
          };
          modules = defaultModules ++ modules;
        };
    in
    {
      nixosConfigurations = {
        asus-tuf = mkNixosSystem { modules = [ ./hosts/asus-tuf ]; };
        thinkpad-x1-g9 = mkNixosSystem {
          modules = [
            ./hosts/thinkpad-x1-g9
            inputs.nixos-hardware.nixosModules.lenovo-thinkpad-x1-9th-gen
          ];
        };
        asus-zenbook = mkNixosSystem { modules = [ ./hosts/asus-zenbook ]; };
        thinkbook-16 = mkNixosSystem { modules = [ ./hosts/thinkbook-16 ]; };
      };
    };
}
