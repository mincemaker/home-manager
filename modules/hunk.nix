{ config, lib, pkgs, ... }:

let
  cfg = config.programs.hunk;
in {
  config = lib.mkIf cfg.enable {
    programs.hunk = {
      package = pkgs.hunk;
      enableGitIntegration = true;
      enableJujutsuIntegration = true;
      enableClaudeIntegration = true;
    };
  };
}
