{
  description = "Home Manager configuration of mince";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Linux only
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    arto.url = "github:arto-app/Arto";
    xremap-flake.url = "github:xremap/nix-flake";

    cage = {
      url = "github:Warashi/cage";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    guard-and-guide = {
      url = "github:kawarimidoll/guard-and-guide";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    try.url = "github:tobi/try";

    # macOS only
    nix-secure-enclave-key = {
      url = "github:x-ryoppippi/secure-enclave-key";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 共通
    llm-agents.url = "github:numtide/llm-agents.nix";
    hunk = {
      url = "github:modem-dev/hunk";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    slash-criticalthink = {
      url = "github:abagames/slash-criticalthink";
      flake = false;
    };
    agent-skills = {
      url = "github:Kyure-A/agent-skills-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    anthropic-skills = {
      url = "github:anthropics/skills";
      flake = false;
    };
    agent-browser = {
      url = "github:vercel-labs/agent-browser";
      flake = false;
    };
    awesome-copilot = {
      url = "github:github/awesome-copilot";
      flake = false;
    };
    mizchi-skills = {
      url = "github:mizchi/skills";
      flake = false;
    };
    apm-guide = {
      url = "github:microsoft/apm";
      flake = false;
    };
    mizchi-explainer = {
      url = "github:mizchi/explainer";
      flake = false;
    };
    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };
    jj-skills = {
      url = "github:hotthoughts/jj-skills";
      flake = false;
    };
    declscope = {
      url = "github:mpyw/declscope";
      flake = false;
    };
    claude-plugins-community = {
      url = "github:anthropics/claude-plugins-community";
      flake = false;
    };
    archify = {
      url = "github:tt-a1i/archify";
      flake = false;
    };
    yomiyasu = {
      url = "github:nanaism/yomiyasu";
      flake = false;
    };
    ponytail = {
      url = "github:DietrichGebert/ponytail";
      flake = false;
    };
    be-ambitious = {
      url = "github:robonuggets/be-ambitious";
      flake = false;
    };
    workmux = {
      url = "github:raine/workmux";
      flake = false;
    };
  };

  outputs =
    { nixpkgs, home-manager, nix-darwin, ... } @ inputs:
    {
      # Linux: standalone home-manager (CachyOS)
      homeConfigurations."mince" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages."x86_64-linux";
        modules = [
          inputs.xremap-flake.homeManagerModules.default
          inputs.agent-skills.homeManagerModules.default
          inputs.hunk.homeManagerModules.default
          inputs.try.homeModules.default
          ./modules/agent-skills.nix
          ./home/linux.nix
          {
            nixpkgs.config.allowUnfreePredicate = pkg:
              builtins.elem (nixpkgs.lib.getName pkg) [ "nvidia-x11" "nvidia" ];
            nixpkgs.config.nvidia.acceptLicense = true;
          }
        ];
        extraSpecialArgs = {
          inherit inputs;
          inherit (inputs) zen-browser slash-criticalthink cage guard-and-guide arto llm-agents mizchi-explainer;
        };
      };

      # macOS: nix-darwin (home-managerを内包)
      darwinConfigurations."mince-mac" = nix-darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        modules = [ ./nix-darwin/default.nix ];
        specialArgs = { inherit inputs; };
      };
    };
}
