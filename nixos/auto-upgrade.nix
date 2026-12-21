{
  lib,
  config,
  ...
}:
with lib;
let
  cfg = config.my.autoUpgrade;
in {
  options.my.autoUpgrade = {
    headless = mkEnableOption "headless upgrades: switch live and reboot when kernel/initrd changed";
  };

  config = mkMerge [
    {
      # flake.lock is bumped daily by CI (.github/workflows/update-flake-lock.yml)
      system.autoUpgrade = {
        enable = true;
        flake = "github:RSWilli/nixos";
        flags = ["--refresh"];
        randomizedDelaySec = "45min";
        persistent = true;
        allowReboot = cfg.headless;
        # headless hosts switch live, desktops apply on next reboot
        operation =
          if cfg.headless
          then "switch"
          else "boot";
      };

      # builds (upgrades and manual ones) only use otherwise idle CPU and disk time
      nix.daemonCPUSchedPolicy = "idle";
      nix.daemonIOSchedClass = "idle";

      # don't drain laptop batteries, holds on machines without a battery
      systemd.services.nixos-upgrade.unitConfig.ConditionACPower = true;
    }

    (mkIf cfg.headless {
      system.autoUpgrade = {
        dates = "04:00";
        # a slow build must not lead to a reboot during the day
        rebootWindow = {
          lower = "01:00";
          upper = "06:00";
        };
      };
    })

    # desktops are usually off at night, so instead of a fixed time
    # upgrade 30 min after boot and then daily while running
    (mkIf (!cfg.headless) {
      systemd.services.nixos-upgrade.startAt = mkForce [];
      systemd.timers.nixos-upgrade = {
        wantedBy = ["timers.target"];
        timerConfig = {
          OnBootSec = "30min";
          OnUnitActiveSec = "1d";
        };
      };
    })
  ];
}
