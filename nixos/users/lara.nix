{
  lib,
  config,
  ...
}:
with lib;
let
  cfg = config.my.users;
in {
  options.my.users = {
    lara = {
      enable = mkEnableOption "enable lara user";
    };
  };

  config = mkIf cfg.lara.enable {
    age.secrets.password-lara.file = ../../secrets/password-lara.age;

    users.users = {
      lara = {
        isNormalUser = true;
        description = "Lara";
        extraGroups = [
          "audio"
          "avahi"
          "networkmanager"
          "render"
          "video"
          "wheel"
        ];

        hashedPasswordFile = config.age.secrets.password-lara.path;
      };
    };
  };
}
