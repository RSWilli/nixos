# SMB share for quick file transfer, guest access, only reachable via the netbird VPN
{
  lib,
  config,
  ...
}:
with lib; let
  cfg = config.my.server.share;

  vpnInterface = config.services.netbird.clients.default.interface;
in {
  options.my.server.share = {
    enable = mkEnableOption "SMB file share";
  };

  config = mkIf cfg.enable {
    services.samba = {
      enable = true;
      # no NetBIOS discovery or domain membership, clients connect by name
      nmbd.enable = false;
      winbindd.enable = false;

      settings = {
        global = {
          "server min protocol" = "SMB3";
          "map to guest" = "Bad User";
        };

        share = {
          path = "/var/lib/share";
          "read only" = "no";
          "guest ok" = "yes";
          "guest only" = "yes";
          # all files belong to the guest account, regardless of the client
          "force user" = "nobody";
          "force group" = "nogroup";
        };
      };
    };

    systemd.tmpfiles.rules = ["d /var/lib/share 0775 nobody nogroup -"];

    # not forwarded by the router, and only opened on the VPN interface, not the LAN
    networking.firewall.interfaces.${vpnInterface}.allowedTCPPorts = [445];
  };
}
