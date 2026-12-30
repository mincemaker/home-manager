{ config, ... }:

let
  inherit (config.lib.file) mkOutOfStoreSymlink;
  piCfgDir = "${config.home.homeDirectory}/.config/home-manager/modules/pi";
in {
  programs.pi-coding-agent = {
    enable = true;
    package = null;
    mutableSettings = true;
    settings = {
      defaultProvider = "openai";
      defaultModel = "gpt-6.2-sol";
      packages = [
        "npm:pi-subagents"
        "npm:pi-web-access"
        "npm:pi-better"
        "npm:pi-prompt-template-model"
        "npm:pi-powerline-footer"
        "git:github.com/nicobailon/visual-explainer"
        "git:github.com/DietrichGebert/ponytail"
        "git:github.com/ayghri/i-have-adhd"
        "git:github.com/michael-denyer/pstack-claude"
        "npm:@juicesharp/rpiv-todo"
      ];
    };
  };

  home.file = {
    ".pi/agent/prompts/commit.md".source =
      mkOutOfStoreSymlink "${piCfgDir}/prompts/commit.md";
    ".pi/agent/keybindings.json".source =
      mkOutOfStoreSymlink "${piCfgDir}/keybindings.json";
    ".pi/agent/AGENTS.md".source =
      mkOutOfStoreSymlink "${piCfgDir}/instructions.md";
    ".pi/agent/extensions".source =
      mkOutOfStoreSymlink "${piCfgDir}/extensions";
  };
}
