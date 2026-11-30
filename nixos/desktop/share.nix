# mounts the homelab SMB share (see ../server/share.nix) via the netbird VPN
{
  lib,
  config,
  ...
}:
with lib; let
  cfg = config.my.desktop;
in {
  config = mkIf (cfg.gnome.enable || cfg.kde.enable || cfg.niri.enable) {
    fileSystems."/mnt/share" = {
      device = "//homelab.netbird.cloud/share";
      fsType = "cifs";
      options = [
        "guest"
        # mount on first access, so boot does not depend on the VPN
        "noauto"
        "x-systemd.automount"
        "x-systemd.idle-timeout=5min"
        "x-systemd.mount-timeout=10s"
        "_netdev"
        # writable for every local user
        "file_mode=0666"
        "dir_mode=0777"
      ];
    };
  };
}
