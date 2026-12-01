{
  lib,
  config,
  ...
}:
with lib; let
  cfg = config.my.autoUpgrade;
in {
  options.my.autoUpgrade = {
    enable = mkEnableOption "auto upgrade system";
    headless = mkEnableOption "headless upgrades: switch live and reboot when kernel/initrd changed";
  };

  config = mkIf cfg.enable {
    system.autoUpgrade = {
      enable = true;
      flake = "github:RSWilli/nixos";
      flags = ["--refresh"];
      dates = "04:00";
      randomizedDelaySec = "45min";
      persistent = true;
      allowReboot = cfg.headless;
      # headless hosts switch live, desktops apply on next reboot
      operation =
        if cfg.headless
        then "switch"
        else "boot";
    };
  };
}
