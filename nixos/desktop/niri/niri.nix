{
  lib,
  config,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.my.desktop.niri;

  toToml = pkgs.formats.toml {};

  wallpaper = ../../../static/wallpaper.jpg;

  noctaliaConfigToml = toToml.generate "config.toml" {
    backdrop.enabled = true;
    wallpaper = {
      enabled = true;
      default.path = wallpaper;
    };

    bar = {
      default = {
        capsule = true;
        margin_edge = 0;
        margin_ends = 0;
        radius = 0;
        shadow = false;
        start = [
          "launcher"
          "workspaces"
        ];
      };
    };
    widget = {
      bluetooth.show_label = true;
      clock.format = "{:%A %d.%m.%Y %T (%z %Z)}";
      control-center.glyph = "adjustments-horizontal";
    };
    desktop_widgets = {
      enabled = false;
    };
    idle = {
      behavior = {
        lock = {
          action = "lock";
          enabled = true;
          timeout = 600;
        };
        lock-and-suspend = {
          action = "lock_and_suspend";
          enabled = false;
          timeout = 900;
        };
        screen-off = {
          action = "screen_off";
          enabled = true;
          timeout = 660;
        };
      };
      behavior_order = [
        "lock"
        "screen-off"
        "lock-and-suspend"
      ];
    };
    location = {
      address = "Leipzig, Germany";
    };
    theme = {
      mode = "light";
      source = "wallpaper";
      wallpaper_scheme = "vibrant";
    };
    osd.kinds.media = false; # no notification for playing media

    # the first-run setup wizard writes noctalia's bundled wallpaper into the
    # state overrides, which then shadow the wallpaper declared above. Nothing
    # it asks for is left undeclared here, so skip it.
    shell.setup_wizard_enabled = false;

    shell.offline_mode = true;
  };
in {
  options.my.desktop.niri = {
    enable = mkEnableOption "niri";
  };

  config = mkIf cfg.enable {
    programs.niri = {
      enable = true;
    };

    # greetd ignores services.displayManager.autoLogin; its autologin is
    # initial_session, which skips the greeter only on the first login after boot
    services.greetd.settings.initial_session = mkIf config.my.desktop.enableAutoLogin {
      user = config.services.displayManager.autoLogin.user;
      command = getExe' config.programs.niri.package "niri-session";
    };

    services.displayManager.noctalia-greeter = {
      enable = true;

      # Optional configuration
      # https://docs.noctalia.dev/greeter/configuration/
      settings = {
        session.default = "niri";

        appearance = {
          # "Synced" is the slot the palette below occupies; a complete
          # [appearance.palette] here wins over whatever sync.toml holds, so the
          # greeter theme stays declarative instead of depending on the shell's
          # "Sync Now" button.
          scheme = "Synced";
          theme_mode = "light"; # matches theme.mode above

          # Run the following command to generate a palette from the wallpaper:
          #   noctalia theme static/wallpaper.jpg --scheme vibrant --light
          palette = {
            primary = "#5c700f";
            on_primary = "#fafaf9";
            secondary = "#26630d";
            on_secondary = "#fafafa";
            tertiary = "#15624b";
            on_tertiary = "#fbfbfa";
            error = "#fd4663";
            on_error = "#fafaf9";
            surface = "#f1f9d2";
            on_surface = "#1a1b18";
            surface_variant = "#e0f29c";
            on_surface_variant = "#5c5e55";
            outline = "#86944f";
            shadow = "#d3d8c0";
            hover = "#e8f5b8";
            on_hover = "#1a1b18";
          };

          wallpaper = {
            path = "${wallpaper}";
            fill_mode = "crop"; # noctalia's default
          };
        };

        cursor = {
          theme = "Adwaita";
          size = 24;
          path = "${pkgs.adwaita-icon-theme}/share/icons";
        };
      };
    };

    # wifi and bluetooth, required by noctalia
    my.wifi.enable = true;
    systemd.services.NetworkManager-wait-online.enable = false;
    hardware.bluetooth.enable = true;

    # power management, required by noctalia
    services.upower.enable = true;
    services.power-profiles-daemon.enable = true;

    services.gnome.gnome-keyring.enable = true;

    # removable drives: gvfs lets nautilus list/mount volumes (plus trash, MTP),
    # udiskie replaces gnome-shell's automounting on plug-in
    services.gvfs.enable = true;
    services.udisks2.enable = true;
    systemd.user.services.udiskie = {
      description = "udiskie automounter";
      wantedBy = ["graphical-session.target"];
      partOf = ["graphical-session.target"];
      after = ["graphical-session.target"];
      serviceConfig = {
        ExecStart = "${pkgs.udiskie}/bin/udiskie --automount --notify --tray";
        Restart = "on-failure";
      };
    };

    environment.systemPackages = with pkgs; [
      noctalia
      xwayland-satellite

      alacritty

      seahorse # gnome keyring manager

      loupe # gnome image viewer
      showtime
      decibels
      papers
      file-roller # gnome archive manager

      nautilus # file manager

      nirimod # graphical niri configuration editor

      # a region screenshot tool: copied to the clipboard right away, then opened in
      # satty for scribbling; every edit re-copies, Enter/Esc closes.
      # the screen is frozen first, because slurp grabbing the pointer makes apps
      # drop hover state before grim captures
      (writeShellApplication {
        name = "screenshot-region";
        runtimeInputs = [wayfreeze grim slurp procps wl-clipboard satty];
        text = ''
          img=$(mktemp --suffix=.png)
          trap 'rm -f "$img"' EXIT
          export img
          # wayfreeze only ends when killed, so its exit status is always 143
          # shellcheck disable=SC2016
          wayfreeze --after-freeze-cmd 'region=$(slurp -d) && grim -g "$region" "$img"; pkill -x wayfreeze' || true
          [ -s "$img" ] || exit 0
          wl-copy --type image/png < "$img"
          satty --filename "$img" \
            --initial-tool brush \
            --copy-command wl-copy \
            --auto-copy \
            --disable-notifications \
            --actions-on-enter exit \
            --actions-on-escape exit
        '';
      })
    ];

    environment.sessionVariables = {
      # point at a fixed location whose config is symlinked into the store via
      # environment.etc below; keeping the path stable lets noctalia pick up
      # config reloads instead of requiring a new session on every rebuild.
      NOCTALIA_CONFIG_HOME = "/etc/noctalia";
      # make runtime changes to noctalia config temporary:
      NOCTALIA_STATE_HOME = "/tmp/noctalia-state";

      NIRI_CONFIG = "/etc/niri/config.kdl";
    };

    environment.etc = {
      # noctalia appends "/noctalia" to NOCTALIA_CONFIG_HOME itself, so the config
      # dir it actually reads is /etc/noctalia/noctalia.
      "noctalia/noctalia/config.toml" = {
        source = noctaliaConfigToml;
      };
      "niri/config.kdl" = {
        source = ./config.kdl;
      };
    };
  };
}
