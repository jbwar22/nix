{ config, ns, lib, clib, pkgs, ...}:

let
  inherit (ns)
  cfg
  ecfg
  eopt;
  inherit (builtins)
  mapAttrs;
  inherit (lib)
  mkDefault
  mkEnableOption
  mkIf
  mkOption;
  inherit (lib.types)
  str;
  inherit (clib)
  conditionChain
  escapeSingleQuotes
  systembusNotify;
in {
  options = eopt {
    enableNotifications = mkEnableOption "send messages via systembus-notify";
    upsName = mkOption {
      type = str;
      default = "${config.custom.common.opts.host.hostname}-ups";
    };
  };

  config = ecfg {
    # Configured for BX1500M
    services.apcupsd = {
      enable = true;
      # see apcupsd.conf(5)
      configText = ''
        UPSNAME ${cfg.upsName}
        UPSTYPE usb
        NISIP 127.0.0.1
        BATTERYLEVEL 10
        MINUTES 5
      '';
      hooks = let
        # runs as `echo '${commands}' >> "$out/${eventname}"`, so we need to escape single quotes
        # see nixos/modules/services/monitoring/apcupsd.nix
        notify = body: escapeSingleQuotes (systembusNotify pkgs "UPS" body);
        events = import ./events.nix cfg.upsName;
        generatedHooks = mapAttrs (event: options:
          mkIf cfg.enableNotifications (
            mkIf (options.wallMessage != null || options.conditionalWallMessage != null) (
              conditionChain [{
                c = options.wallMessage != null;
                v = notify options.wallMessage;
              } {
                c = options.conditionalWallMessage != null;
                v = options.conditionalCommands (notify options.conditionalWallMessage);
              }] ""
            )
          )
        ) events;
      in generatedHooks;
    };

    services.systembus-notify.enable = mkDefault cfg.enableNotifications;
  };
}
