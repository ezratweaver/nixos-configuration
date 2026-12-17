{ config, ... }:
let
  # Link into the repo checkout instead of the Nix store, so edits apply without a rebuild
  # and programs (such as Lazy writing lazy-lock.json) can write back to the repo.
  dotfiles = "${config.home.homeDirectory}/nixos-configuration/configuration/home/dotfiles";
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${path}";
in
{
  home.file = {
    ".config/hypr/" = {
      source = ./hypr;
      recursive = true;
    };

    ".config/nvim".source = link "nvim";

    ".zshrc".source = link "zsh/zshrc";

    ".config/kitty".source = link "kitty";

    ".config/walker".source = link "walker";

    ".config/waybar".source = link "waybar";

    ".config/quickshell/desktop".source = link "quickshell";

    ".config/swayosd".source = link "swayosd";

    ".config/opencode/" = {
      source = ./opencode;
      recursive = true;
    };

    ".config/opencode/AGENTS.md".source = ./agents/AGENTS.md;

    ".codex/AGENTS.md".source = ./agents/AGENTS.md;

    ".claude/CLAUDE.md".source = ./agents/AGENTS.md;
  };
}
