{
  lib,
  config,
  pkgs,
  ...
}:
with lib; let
  cfg = config.my.desktop.communication;
in {
  options.my.desktop.communication = {
    matrix = mkEnableOption "matrix";
    discord = mkEnableOption "discord";
    teamspeak = mkEnableOption "teamspeak";
  };

  config = mkMerge [
    (
      mkIf cfg.matrix {
        environment.systemPackages = [
          pkgs.element-desktop
        ];
      }
    )
    (
      mkIf cfg.discord {
        environment.systemPackages = [
          pkgs.discord
        ];
      }
    )
    # disabled until https://github.com/NixOS/nixpkgs/pull/601375 lands in unstable
    # (
    #   mkIf cfg.teamspeak {
    #     environment.systemPackages = [
    #       pkgs.teamspeak6-client
    #     ];
    #   }
    # )
  ];
}
