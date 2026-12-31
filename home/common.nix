{ config, lib, pkgs, inputs, ... }:

{
  imports = [
    ../modules/antigravity-cli.nix
    ../modules/claude.nix
    ../modules/tmux.nix
    ../modules/cage.nix
    ../modules/guard-and-guide.nix
    ../modules/herdr-app.nix
    ../modules/hunk.nix
    ../modules/pi.nix
  ];

  home = {
    packages = [
      pkgs.sesh
      pkgs.tealdeer
      pkgs.zsh-completions
      pkgs.nixd
      pkgs.nil
      pkgs.uv
      pkgs.fence
      pkgs.moralerspace-hw
      pkgs.moralerspace-hwjpdoc
      pkgs.rmpc
      pkgs.fd
      pkgs.cargo-audit
      pkgs.gitleaks
      # Remove this override once nixpkgs keifu declares oniguruma and uses a compatible libgit2.
      (pkgs.keifu.overrideAttrs (old: {
        buildInputs = old.buildInputs ++ [ pkgs.oniguruma ];
        preBuild = (old.preBuild or "") + ''
          export LIBGIT2_NO_VENDOR=0
        '';
      }))
    ] ++ (with inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
      codex
      crush
      pi
      rtk
      # llm-agents wraps the chromium from its own nixpkgs, which can lag behind ours.
      # Rewrap the cached binary with our chromium instead of rebuilding it.
      (if pkgs.stdenv.hostPlatform.isLinux then
        pkgs.symlinkJoin {
          name = "agent-browser";
          paths = [ agent-browser ];
          nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
          postBuild = ''
            rm -r $out/bin
            mkdir $out/bin
            makeWrapper ${agent-browser}/bin/.agent-browser-wrapped $out/bin/agent-browser \
              --set AGENT_BROWSER_EXECUTABLE_PATH ${pkgs.chromium}/bin/chromium
          '';
        }
      else agent-browser)
      antigravity-cli
      apm
      workmux
    ]);

    sessionVariables = {
      LANG = "ja_JP.UTF-8";
      EDITOR = "vim";
    };

    sessionPath = [
      "$HOME/.local/bin"
    ];
  };

  xdg.dataFile."gh/extensions/gh-secure/gh-secure".source = "${inputs.gh-secure}/gh-secure";

  programs = {
    git = {
      enable = true;
      ignores = [
        ".DS_Store"
        "**/.claude/settings.local.json"
        "z-ai/"
        ".env"
        ".serena*"
        "*~"
        ".jj"
        ".direnv"
        ".nvim.lua"
        ".nvimlog"
        "nvim.log"
        ".aider*"
        ".codanna*"
        ".fastembed_cache"
        "*.zwc"
        "**/.claude/.cc-writes/"
        "id_rsa"
        "id_dsa"
        "id_ecdsa"
        "id_ecdsa_sk"
        "id_ed25519"
        "id_ed25519_sk"
      ];
      settings = {
        core.autocrlf = "input";
        filter."jsonsort".clean = ''jq -S 'walk(if type=="array" then sort else . end)' '';
      };
    };
    mergiraf = {
      enable = true;
      enableGitIntegration = true;
      enableJujutsuIntegration = true;
    };
    hunk.enable = true;
    try.enable = true;

    nh = {
      enable = true;
      flake = "${config.home.homeDirectory}/.config/home-manager";
      clean = {
        enable = true;
        extraArgs = [ "--keep" "20" "--no-gcroots" ];
      };
    };

    zsh = {
      enable = true;
      dotDir = "${config.xdg.configHome}/zsh";
      enableCompletion = true;
      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;
      defaultKeymap = "emacs";

      completionInit = ''
        autoload -Uz compinit
        if [[ -n ''${ZDOTDIR:-$HOME}/.zcompdump(#qN.mh+24) ]]; then
          compinit
        else
          compinit -C
        fi
      '';

      history = {
        path = "${config.home.homeDirectory}/.zsh_history";
        size = 1000000;
        save = 1000000;
        ignoreDups = true;
        ignoreAllDups = true;
        ignoreSpace = true;
        share = true;
        extended = true;
      };

      shellAliases = {
        where = "command -v";
        j = "jobs -l";
        la = "ls -a";
        ll = "ls -ltrAF";
        l = "ls -lh";
        du = "du -h";
        df = "df -h";
      };

      initContent = lib.mkMerge [
        (lib.mkBefore ''
          export CARAPACE_EXCLUDES=git,starship
        '')
        ''
          setopt auto_menu auto_cd correct auto_name_dirs auto_remove_slash
          setopt extended_glob list_types no_beep always_last_prompt
          setopt auto_param_keys auto_pushd pushd_ignore_dups prompt_subst cdable_vars

          zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
          zstyle ':completion:*' list-colors ''${(s.:.)LS_COLORS}
          setopt complete_aliases

          bindkey "^?" backward-delete-char
          bindkey "^H" backward-delete-char
          bindkey "^[[3~" delete-char
          [[ -n ''${terminfo[khome]} ]] && bindkey "''${terminfo[khome]}" beginning-of-line
          [[ -n ''${terminfo[kend]}  ]] && bindkey "''${terminfo[kend]}"  end-of-line

          autoload -Uz history-search-end
          zle -N history-beginning-search-backward-end history-search-end
          zle -N history-beginning-search-forward-end  history-search-end
          bindkey "^p" history-beginning-search-backward-end
          bindkey "^n" history-beginning-search-forward-end

          WORDCHARS="''${WORDCHARS:s,/,,}"

          zstyle ':fzf-tab:*' fzf-command fzf
          zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
        ''
        (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin ''
          # Carapace shows basenames, so a trailing directory must not seed the query.
          zstyle -e ':fzf-tab:complete:*:' query-string '
            reply=(prefix input first)
            if [[ $PREFIX == */ && ''${_comps[''${words[1]}]} == _carapace_completer ]]; then
              reply=(prefix)
            fi
          '
        '')
        (lib.mkAfter ''
          [[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
        '')
      ];

      plugins = [
        {
          name = "fzf-tab";
          src = "${pkgs.zsh-fzf-tab}/share/fzf-tab";
        }
      ];
    };

    fish = {
      enable = true;

      shellAbbrs = {
        j = "jobs -l";
        l = "eza -l --binary";
        ll = "eza -l -A -F --sort=modified";
        du = "du -h";
        df = "df -h";
      };

      shellAliases = {
        where = "type -a";
      };

      interactiveShellInit = lib.mkMerge [
        ''
          # 起動時の挨拶メッセージを非表示
          set -g fish_greeting

          # Ctrl+P / Ctrl+N で履歴のプレフィックス検索
          bind \cp history-prefix-search-backward
          bind \cn history-prefix-search-forward
        ''
        (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin ''
          # ローカル設定があれば読み込み
          if test -f ~/.config/fish/config.local.fish
            source ~/.config/fish/config.local.fish
          end
        '')
      ];

      plugins = [
        {
          name = "foreign-env";
          src = pkgs.fishPlugins.foreign-env.src;
        }
      ];
    };

    carapace = {
      enable = true;
      enableZshIntegration = true;
      enableFishIntegration = false;
    };

    starship.enable = true;

    zoxide.enable = true;

    fzf = let
      fileCommand = "fd --type f --hidden --exclude .git";
    in {
      enable = true;
      defaultCommand = fileCommand;
      fileWidget.command = fileCommand;
      # An explicit root bypasses the ignore on z-ai itself without disabling ignore rules.
      fileWidget.zsh.command = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin ''
        if [ -d z-ai ] && [ ! -L z-ai ]; then
          ${fileCommand} --exclude /z-ai && ${fileCommand} . z-ai
        else
          ${fileCommand}
        fi
      '';
      changeDirWidget.command = "fd --type d --hidden --exclude .git";
    };

    mise = {
      enable = true;
      # mise dot needs a newer mise than nixpkgs ships: use Homebrew's on macOS, pacman's on Linux.
      package = pkgs.runCommand "mise" {
        meta.mainProgram = "mise";
      } ''
        mkdir -p $out/bin
        ln -s ${if pkgs.stdenv.hostPlatform.isDarwin then "/opt/homebrew/bin/mise" else "/usr/bin/mise"} $out/bin/mise
      '';
    };

    chawan = {
      enable = true;
      settings = {
        buffer.images = true;
      };
    };

    jujutsu = {
      enable = true;
      settings = {
        user = {
          name = "mincemaker";
          email = "mince@hey.com";
        };
        aliases = {
          tug = ["bookmark" "move" "--from" "heads(::@- & bookmarks())" "--to" "@-"];
        };
      };
    };
  };
}
