{ config, utils, ns, lib, ... }:

let
  inherit (ns)
  cfg
  ecfg
  eopt;
  inherit (lib)
  genAttrs
  mapAttrs
  mkForce
  mkMerge
  mkOption
  mkOverride;
  inherit (lib.types)
  listOf
  str;
in {
  options = eopt {
    newPamServices = mkOption {
      type = listOf str;
      default = [];
      description = "services to use pam fprint auth that do not have any auth rules";
    };
    replacePamServices = mkOption {
      type = listOf str;
      default = [];
      description = "services to use pam fprint auth that already has an auth rule to use the login substack";
    };
  };

  config = ecfg {
    services.fprintd = {
      enable = true;
      enablePam = false;
    };

    security.pam.services = let
      lcfg = config.security.pam.services.login.rules.auth;
      ruleOptsBasic = [ "args" "control" "enable" "modulePath" "settings" ];
      ruleOptsAll = ruleOptsBasic ++ [ "order" ];
      fixRule = rule: ruleOpts: extra: mkMerge [
        (genAttrs ruleOpts (roptn: mkOverride 99 rule.${roptn}))
        { enable = mkOverride 98 true; }
        (mapAttrs (_: ropt: mkOverride 97 ropt) extra)
      ];
    in mkMerge [
      {
        fprint_login_auth = {
          useDefaultRules = false;
          rules.auth = {
            unix = fixRule lcfg.unix ruleOptsAll { };
            fprintd = fixRule lcfg.fprintd ruleOptsBasic {
              order = lcfg.unix.order + 1;
            };
            deny = fixRule lcfg.deny ruleOptsAll { };
          };
        };
      }
      (genAttrs cfg.newPamServices (_: {
        useDefaultRules = false;
        rules.auth = utils.pam.autoOrderRules [{
          name = "fprint_login_auth";
          control = "substack";
          modulePath = "fprint_login_auth";
        }];
      }))
      (genAttrs cfg.replacePamServices (_: {
        rules.auth.login.modulePath = mkForce "fprint_login_auth";
      }))
    ];

    custom.nixos.behavior.impermanence.paths = [ "/var/lib/fprint" ];
  };
}
