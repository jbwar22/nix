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
    secretsDir = mkOption {
      type = types.str;
      default = "/run/user/1000/agenix";
    };
    keyPath = mkOption {
      type = types.str;
      default = "${config.home.homeDirectory}/.local/share/agenix/pq.txt";
    };
  };

  config = ecfg {
    age = {
      secretsDir = cfg.secretsDir;
      identityPaths = [ cfg.keyPath ];
      secrets = (
        loadAgeSecretsFromDir ../../../../secrets/agenix/users/${config.home.username}/common
      ) // (
        loadAgeSecretsFromDir ../../../../secrets/agenix/users/${config.home.username}/${config.custom.common.opts.host.hostname}
      );
    };


    custom.home.behavior.impermanence.paths = [ ".local/share/agenix" ];
  };
}
