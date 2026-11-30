{ ns, lib, clib, pkgs, ...}:

let
  inherit (ns)
  cfg
  ecfg
  eopt;
  inherit (builtins)
  mapAttrs
  replaceStrings;
  inherit (lib)
  mkEnableOption
  mkIf;
  inherit (clib)
  conditionChain
  systembusNotify;
in {
  options = eopt {
    enableSystemBusNotify = mkEnableOption "send messages via systembus-notify";
  };

  config = ecfg {
    # Configured for BX1500M
    services.apcupsd = {
      enable = true;
      # see apcupsd.conf(5)
      configText = ''
        UPSTYPE usb
        NISIP 127.0.0.1
        BATTERYLEVEL 10
        MINUTES 5
      '';
      hooks = let
        # runs as `echo '${commands}' >> "$out/${eventname}"`, so we need to escape single quotes
        # see nixos/modules/services/monitoring/apcupsd.nix
        notify = body: replaceStrings [ "'" ] [ "'\\''" ] (systembusNotify pkgs "UPS" body);
        events = import ./events.nix;
        generatedHooks = mapAttrs (event: options:
          mkIf cfg.enableSystemBusNotify (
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
  };
}
