{ config, lib, pkgs, inputs, ... }:

let
  cfg = config.programs.guard-and-guide;
  system = pkgs.stdenv.hostPlatform.system;
in {
  options.programs.guard-and-guide = {
    rules = lib.mkOption {
      type = lib.types.lines;
      default = ''
        version = 1

        [[rules]]
        matcher = "File"
        regex = '/\.env($|[^r])'
        message = "Access to .env files is prohibited. Ask the user to check or provide the values you need."

        [[rules]]
        matcher = "File"
        regex = '\.ssh/'
        message = "Access to SSH keys is prohibited. Ask the user to handle SSH-related operations."

        [[rules]]
        matcher = "File"
        regex = '\.aws/'
        message = "Access to AWS credentials is prohibited. Ask the user to check or provide AWS configuration."

        [[rules]]
        matcher = "File"
        regex = '\.git-credentials$|\.netrc$|\.npmrc$'
        message = "Access to credential files is prohibited. Ask the user to handle credentials."

        [[rules]]
        matcher = "File"
        regex = 'id_rsa|id_ed25519'
        message = "Access to private keys is prohibited. Ask the user to handle key-related operations."

        [[rules]]
        matcher = "File"
        regex = 'secrets|token'
        message = "Access to files containing secrets/tokens is prohibited. Ask the user to provide the values you need."

        [[rules]]
        matcher = "Write|Edit"
        regex = '\.lock$'
        message = "Lock files are read-only. Do not modify them directly."

        # Lets `git stash push` through by requiring the word before `push` not to be `stash`.
        # Not written as (?<!stash): the engine has no lookaround, and one invalid regex silently disables every rule.
        [[rules]]
        matcher = "Bash"
        regex = ''''(?x)
        \b(?i:git)
        (
          \b (\\\r?\n | [^;|&\n])*
          (
            # the word before push is not "stash"
            [^h\s\\;|&] | \\[\\\x20\t] | [^s;|&\n]h | [^a;|&\n]sh | [^t;|&\n]ash | [^s;|&\n]tash | [^\s;|&]stash
            # it is "stash", but as a path: `-C stash`, `"-C" stash`, `my\ stash`, `> stash`
            | \\\sstash | (\s["\x27\\$]*-[^\s;|&]*|[<>])(\s|\\\r?\n)+stash
          )
        )?
        ([\x20\t"\x27]|\\\r?\n)+push\b''''
        message = "Use of 'git push' is prohibited. Ask the user to execute it."

        [[rules]]
        matcher = "Bash"
        regex = '\bgit\b[^;|&\n]*\badd\s+(-A|--all|\.($|[ ;|&]))'
        message = "Do not git-add all files. Specify the files to add."

        [[rules]]
        matcher = "Bash"
        regex = '\bgit\b[^;|&\n]*[\s"\x27]checkout\b'
        message = "Use of 'git checkout' is prohibited. Use 'git switch' for branch switching and 'git restore' for file restoration instead."

        [[rules]]
        matcher = "Bash"
        regex = '\bgit\b[^;|&\n]*\bclean\b[^;|&\n]*-[a-zA-Z]*f'
        message = "Use of 'git clean -f' is prohibited. It deletes untracked files irreversibly. Ask the user to execute it."

        [[rules]]
        matcher = "Bash"
        regex = '\bgit\b[^;|&\n]*\bbranch\b[^;|&\n]*\s-D\b'
        message = "Use of 'git branch -D' is prohibited. Use 'git branch -d' for safe deletion, or ask the user to force-delete."

        [[rules]]
        matcher = "Bash"
        regex = '\bgit\b[^;|&\n]*\bstash\b[^;|&\n]*(drop|clear)\b'
        message = "Use of 'git stash drop/clear' is prohibited. Ask the user to execute it."

        [[rules]]
        matcher = "Bash"
        regex = '(?m)(^|[;&|(]\s*)(env|printenv|export)\b'
        message = "Accessing environment variables is prohibited. Ask the user to check or set environment variables."

        [[rules]]
        matcher = "Bash"
        regex = '\.env\b'
        message = "Access to .env files via bash is prohibited. Ask the user to check or provide the values you need."

        [[rules]]
        matcher = "Bash"
        regex = '\.ssh/'
        message = "Access to SSH keys via bash is prohibited. Ask the user to handle SSH-related operations."

        [[rules]]
        matcher = "Bash"
        regex = '\.aws/'
        message = "Access to AWS credentials via bash is prohibited. Ask the user to check or provide AWS configuration."

        [[rules]]
        matcher = "Bash"
        regex = '\.git-credentials|\.netrc|\.npmrc'
        message = "Access to credential files via bash is prohibited. Ask the user to handle credentials."

        [[rules]]
        matcher = "Bash"
        regex = 'id_rsa|id_ed25519'
        message = "Access to private keys via bash is prohibited. Ask the user to handle key-related operations."

        [[rules]]
        matcher = "Bash"
        regex = '(^|[;&|]\s*)curl\s.*\bgithub\.com\b'
        message = "Do not use curl for GitHub. Use 'gh api \"repos/OWNER/REPO/...\"' instead."

        [[rules]]
        matcher = "Bash"
        regex = '(?m)(^|[;&|(]\s*)(/usr)?/(s?bin|local/bin)/'
        message = "Do not use absolute paths to system binaries. Use the command name directly."
      '';
      description = "Content of ~/.config/guard-and-guide/rules.toml";
    };
  };

  config = {
    home.packages = [ inputs.guard-and-guide.packages.${system}.default ];
    xdg.configFile."guard-and-guide/rules.toml".text = cfg.rules;
  };
}
