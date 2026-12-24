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

    security.pam.services = mkMerge [
      {
        fprintd_unix_login_auth = {
          useDefaultRules = false;
          rules.auth = utils.pam.autoOrderRules [
            {
              name = "unix";
              control = "sufficient";
              modulePath = config.security.pam.pam_unixModulePath;
              settings = {
                likeauth = true;
                nodelay = false;
                nullok = true;
                try_first_pass = true;
              };
            }
            {
              name = "fprintd";
              control = "sufficient";
              modulePath = "${config.services.fprintd.package}/lib/security/pam_fprintd.so";
            }
            {
              name = "deny";
              control = "required";
              modulePath = "${config.security.pam.package}/lib/security/pam_deny.so";
            }
          ];
        };
      }
      (genAttrs cfg.newPamServices (_: {
        useDefaultRules = false;
        rules.auth = utils.pam.autoOrderRules [{
          name = "fprintd_unix_login_auth";
          control = "substack";
          modulePath = "fprintd_unix_login_auth";
        }];
      }))
      (genAttrs cfg.replacePamServices (_: {
        rules.auth.login.modulePath = mkForce "fprintd_unix_login_auth";
      }))
    ];

    custom.nixos.behavior.impermanence.paths = [ "/var/lib/fprint" ];
  };
}
