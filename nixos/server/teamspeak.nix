{
  lib,
  config,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.my.server.teamspeak;

  ts = config.services.teamspeak3;
in {
  options.my.server.teamspeak = {
    enable = mkEnableOption "teamspeak";
  };

  config = mkIf cfg.enable {
    # the upstream module already runs ts3server as its own user with systemd sandboxing
    services.teamspeak3.enable = true;

    # ts3server resolves its license servers once at startup and doesn't retry DNS, so start it
    # only after NetworkManager has a connection (and DNS servers in resolved). Otherwise it
    # shuts down after failing to reach the license server for 2h.
    systemd.services.teamspeak3-server = {
      wants = ["network-online.target"];
      after = ["network-online.target"];
      # the 2h accounting shutdown exits with status 0, so on-failure doesn't restart it
      serviceConfig.Restart = mkForce "always";
    };

    # ts3server keeps refreshing its license files in the data dir, so back the dir up regularly.
    # the sqlite db is copied with .backup to get a consistent snapshot while the server runs
    systemd.services.backup-teamspeak = mkIf config.my.backup.enable {
      startAt = "daily";
      unitConfig.RequiresMountsFor = [config.my.backup.directory];
      path = [pkgs.rsync pkgs.sqlite];
      serviceConfig.Type = "oneshot";
      script = ''
        src=${ts.dataDir}
        dst=${config.my.backup.directory}/teamspeak
        mkdir -p "$dst"
        rsync -a --delete --exclude 'ts3server.sqlitedb*' "$src/" "$dst/"
        sqlite3 "$src/ts3server.sqlitedb" ".backup '$dst/ts3server.sqlitedb'"
      '';
    };

    networking.firewall = {
      # allowedTCPPorts = [ts.fileTransferPort]; # no file transfer allowed
      allowedUDPPortRanges = [
        {
          from = ts.defaultVoicePort;
          to = ts.defaultVoicePort + 10;
        }
      ];
    };
  };
}
