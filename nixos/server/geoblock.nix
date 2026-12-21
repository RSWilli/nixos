# Drops new inbound connections from outside the EU and CH, on all ports. LAN and VPN are not affected,
# neither are replies to outgoing connections.
# The country lists are fetched at runtime into /var/lib/geoblock, nftables reads them from there.
{
  lib,
  config,
  pkgs,
  ...
}:
with lib;
let
  vpnInterface = config.services.netbird.clients.default.interface;

  # EU member states + CH
  countries = ["at" "be" "bg" "ch" "cy" "cz" "de" "dk" "ee" "es" "fi" "fr" "gr" "hr" "hu" "ie" "it" "lt" "lu" "lv" "mt" "nl" "pl" "pt" "ro" "se" "si" "sk"];

  dir = "/var/lib/geoblock";
in {
  config = mkIf config.my.server.enable {
    networking.nftables = {
      enable = true;

      # the sets stay empty (all public access dropped) until geoblock-update ran once
      tables.geoblock = {
        family = "inet";
        content = ''
          set allow4 {
            type ipv4_addr
            flags interval
            auto-merge
            include "${dir}/allow4*.nft"
          }

          set allow6 {
            type ipv6_addr
            flags interval
            auto-merge
            include "${dir}/allow6*.nft"
          }

          # runs before the NixOS firewall, which still decides about everything accepted here
          chain input {
            type filter hook input priority filter - 1; policy accept;
            ct state != new accept
            iifname { "lo", "${vpnInterface}" } accept
            ip saddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 100.64.0.0/10, 169.254.0.0/16 } accept
            ip6 saddr { ::/128, fe80::/10, fc00::/7 } accept
            ip saddr @allow4 accept
            ip6 saddr @allow6 accept
            drop
          }
        '';
      };
    };

    systemd.services.geoblock-update = {
      description = "Update the geoblock country lists";
      wants = ["network-online.target"];
      after = ["network-online.target"];
      startAt = "weekly";
      path = [pkgs.curl];
      serviceConfig = {
        Type = "oneshot";
        StateDirectory = "geoblock";
      };
      script = ''
        set -euo pipefail
        cd ${dir}
        rm -f ./*.zone

        for cc in ${toString countries}; do
          curl -fsS --retry 3 "https://www.ipdeny.com/ipblocks/data/aggregated/$cc-aggregated.zone" >> 4.zone
          curl -fsS --retry 3 "https://www.ipdeny.com/ipv6/ipaddresses/aggregated/$cc-aggregated.zone" >> 6.zone
        done

        # only plain prefixes end up in the nftables ruleset, fails if a list has none
        v4=$(grep -xE '[0-9.]+/[0-9]+' 4.zone | paste -sd,)
        v6=$(grep -xE '[0-9a-f:]+/[0-9]+' 6.zone | paste -sd,)
        rm -f ./*.zone
        echo "elements = { $v4 }" > allow4.nft
        echo "elements = { $v6 }" > allow6.nft

        systemctl reload nftables
      '';
    };

    # fills the lists on the first boot, afterwards they are cached
    systemd.timers.geoblock-update.timerConfig.OnBootSec = "5min";
  };
}
