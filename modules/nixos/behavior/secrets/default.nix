{ config, lib, clib, ns, ... }:

let
  inherit (ns)
  cfg
  ecfg
  eopt;
  inherit (lib)
  mkOption
  types;
  inherit (clib)
  loadAgeSecretsFromDir;
in {
  options = eopt {
    keyPath = mkOption {
      type = types.str;
      default = "/etc/agenix/pq.txt";
    };
  };

  config = ecfg {
    age = {
      identityPaths = [ cfg.keyPath ];
      secrets = loadAgeSecretsFromDir ../../../../secrets/agenix/hosts/${config.custom.common.opts.host.hostname};
    };


    custom.nixos.behavior.impermanence.paths = [ "/etc/agenix" ];
  };
}
