self:
{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.services.patina;
  command = [ "${cfg.package}/bin/patina" ] ++ lib.optional cfg.tailnet "--tailnet";
  env = {
    ZMX_PICKER_HOSTS = lib.concatStringsSep "," cfg.hosts;
    ZMX_WEB_DEFAULTS = toString (pkgs.writeText "patina-defaults.json" (builtins.toJSON cfg.settings));
  };
  schema = builtins.fromJSON (builtins.readFile ../web/settings.json);
in
{
  options.services.patina = {
    enable = lib.mkEnableOption "Patina session server";
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
    };
    tailnet = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Use the Tailscale listener instead of loopback. Requires a private ACL.";
    };
    hosts = lib.mkOption {
      type = lib.types.listOf (lib.types.strMatching "[a-zA-Z0-9][a-zA-Z0-9-]*");
      default = [ ];
      description = "Additional SSH hostnames.";
    };
    settings = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.oneOf [
          lib.types.str
          lib.types.int
          lib.types.bool
        ]
      );
      default = { };
      description = "Host-wide defaults, overridden by the web settings editor.";
    };
  };
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = lib.all (
          name:
          let
            field = schema.${name};
            value = cfg.settings.${name};
          in
          schema ? ${name}
          && (
            if field ? options then
              builtins.elem value field.options
            else if field ? min then
              builtins.isInt value && value >= field.min && value <= field.max
            else
              builtins.isBool value
          )
        ) (builtins.attrNames cfg.settings);
        message = "Invalid Patina settings; see web/settings.json.";
      }
    ];
    home.packages = [ cfg.package ];
    home.sessionVariables.ZMX_PICKER_HOSTS = env.ZMX_PICKER_HOSTS;
    systemd.user.services.patina = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      Unit.Description = "Patina";
      Service = {
        ExecStart = lib.escapeShellArgs command;
        Environment = lib.mapAttrsToList (k: v: "${k}=${v}") env;
        Restart = "on-failure";
        RestartSec = 10;
      };
      Install.WantedBy = [ "default.target" ];
    };
    launchd.agents.patina = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      enable = true;
      config = {
        ProgramArguments = command;
        EnvironmentVariables = env;
        KeepAlive = true;
        ThrottleInterval = 10;
      };
    };
  };
}
