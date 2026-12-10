{ config, lib, pkgs, inputs, ... }:

let
  cfg = config.programs.cage;
  system = pkgs.stdenv.hostPlatform.system;
in {
  options.programs.cage = {
    enable = lib.mkEnableOption "cage filesystem sandbox tool";
    settings = lib.mkOption {
      type = lib.types.lines;
      description = "Content of ~/.config/cage/presets.yaml";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.cage.settings = lib.mkDefault ''
      presets:
        base:
          allow:
            - "."
            - "${config.xdg.cacheHome}"
            - "${config.xdg.dataHome}"
            - "/tmp"
            - "/private/tmp"
            - "/var/folders"
            - "/private/var/folders"
            - "/Library/Caches"
            - "$HOME/Library/Caches"
            - "/dev"
            - "/dev/tty"
            - "/mnt/development/obsidian"

        claude-code:
          allow:
            - "$CLAUDE_CONFIG_DIR"
            - "$HOME/.claude"
            - "$HOME/.claude.json"
            - "$HOME/.claude.json.backup"
            - "$HOME/.claude.json.lock"
            - "$HOME/.claude.lock"
            - "$HOME/.serena"
            - "$HOME/.agent-browser"
            - "$HOME/.browser-profile"
            - "$HOME/.codex"
            - ".serena"
            - "$HOME/Library/Mobile Documents/iCloud~md~obsidian/Documents/main"

        codex:
          allow:
            - "$HOME/.serena"
            - "$HOME/.agent-browser"
            - "$HOME/.browser-profile"
            - "$HOME/.codex"
            - ".serena"

        npm:
          allow:
            - "$HOME/.npm"
            - "$HOME/.cache/npm"
            - "$HOME/.npmrc"
            - "$HOME/.config/.wrangler"

        antigravity-cli:
          allow:
            - "$HOME/.gemini"

        git-enabled:
          allow-git: true
          allow-keychain: true
          allow:
            - "$HOME/.gnupg"
            - "$XDG_RUNTIME_DIR/gnupg"

      auto-presets:
        - command: claude
          presets:
            - base
            - git-enabled
            - npm
            - claude-code

        - command: agy
          presets:
            - base
            - git-enabled
            - npm
            - antigravity-cli

        - command: git
          presets:
            - base
            - git-enabled
    '';

    home.packages = [ inputs.cage.packages.${system}.default ];
    home.file = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      "Library/Application Support/cage/presets.yaml".text = cfg.settings;
    };
    xdg.configFile = lib.mkIf (!pkgs.stdenv.hostPlatform.isDarwin) {
      "cage/presets.yaml".text = cfg.settings;
    };
  };
}
