{ config, utils, ns, pkgs, lib, clib, ... }:

let
  inherit (ns)
  cfg
  ecfg
  eopt;
  inherit (lib)
  attrNames
  genAttrs
  genAttrs'
  nameValuePair
  mkForce
  mkMerge
  mkOption;
  inherit (lib.types)
  listOf
  number
  str;

  users = config.custom.common.opts.host.users;

  clibUtils = clib.utils utils;

  faillockDir = "/run/fprint_faillock";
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
    faillockMaxTries = mkOption {
      type = number;
      default = 3;
      description = "number of incorrect fingerprint attempts before faillock skips fprintd";
    };
  };

  config = ecfg {
    services.fprintd = {
      enable = true;
      enablePam = false;
    };

    security.pam.services = let
      pamcfg = config.security.pam;
    in mkMerge [
      {
        fprintd_unix_login_auth = {
          useDefaultRules = false;
          rules.auth = clibUtils.mkPamRules [
            {
              name = "exec_check_blank";
              control = {
                success = "faillock_preauth";
                default = "ignore";
              };
              modulePath = "${pamcfg.package}/lib/security/pam_exec.so";
              args = [
                "quiet"
                "expose_authtok"
                "${pkgs.writeShellScript "check_blank" ''
                  [ -z "$(${pkgs.coreutils}/bin/head -c1)" ]
                ''}"
              ];
            }
            {
              name = "unix";
              control = {
                success = "faillock_authsucc";
                new_authtok_reqd = "faillock_authsucc";
                default = "ignore";
              };
              modulePath = pamcfg.pam_unixModulePath;
              settings = {
                likeauth = true;
                try_first_pass = true;
              };
            }
            {
              name = "unix_deny";
              control = "requisite";
              modulePath = "${pamcfg.package}/lib/security/pam_deny.so";
            }
            {
              name = "faillock_preauth";
              control = {
                success = "ok";
                new_authtok_reqd = "ok";
                default = "echo_fprintd_disabled";
              };
              modulePath = "${pamcfg.package}/lib/security/pam_faillock.so";
              settings = {
                preauth = true;
                silent = true;
                deny = cfg.faillockMaxTries;
                unlock_time = 0;
                fail_interval = 604800;
                dir = faillockDir;
                nodelay = true;
              };
            }
            {
              name = "echo_fprintd_pre";
              control = "optional";
              modulePath = "${pamcfg.package}/lib/security/pam_echo.so";
              settings.file = pkgs.writeText "echo_fprintd_pre" "Initializing fingerprint reader";
            }
            {
              name = "fprintd";
              control = {
                success = "faillock_authsucc";
                default = "ignore";
              };
              modulePath = "${config.services.fprintd.package}/lib/security/pam_fprintd.so";
              settings = {
                max-tries = 1;
              };
            }
            {
              name = "faillock_authfail";
              control = {
                default = "die";
              };
              modulePath = "${pamcfg.package}/lib/security/pam_faillock.so";
              settings = {
                authfail = true;
                silent = true;
                deny = cfg.faillockMaxTries;
                unlock_time = 0;
                fail_interval = 604800;
                dir = faillockDir;
                nodelay = true;
              };
            }
            {
              name = "faillock_authsucc";
              control = "optional";
              modulePath = "${pamcfg.package}/lib/security/pam_faillock.so";
              settings = {
                authsucc = true;
                silent = true;
                deny = 0;
                dir = faillockDir;
                nodelay = true;
              };
            }
            {
              name = "permit";
              control = "sufficient";
              modulePath = "${pamcfg.package}/lib/security/pam_permit.so";
            }
            {
              name = "echo_fprintd_disabled";
              control = "optional";
              modulePath = "${pamcfg.package}/lib/security/pam_echo.so";
              settings.file = pkgs.writeText "echo_fprintd_disabled" "Fingerprint reader is disabled";
            }
            {
              name = "faillock_deny";
              control = "requisite";
              modulePath = "${pamcfg.package}/lib/security/pam_deny.so";
            }
          ];
        };
      }
      (genAttrs cfg.newPamServices (_: {
        useDefaultRules = false;
        rules.auth = mkForce (utils.pam.autoOrderRules [{
          name = "fprintd_unix_login_auth";
          control = "substack";
          modulePath = "fprintd_unix_login_auth";
        }]);
      }))
      (genAttrs cfg.replacePamServices (_: {
        rules.auth.login.modulePath = mkForce "fprintd_unix_login_auth";
      }))
    ];

    custom.nixos.behavior.tmpfiles = mkMerge [
      {
        "fprint_faillock" = {
          type = "d";
          path = faillockDir;
          mode = "0755";
          user = "root";
          group = "root";
          age = "-";
        };
      }
      (genAttrs' (attrNames users) (username:
        nameValuePair "fprint_faillock_${username}" {
          type = "f";
          path = "${faillockDir}/${username}";
          mode = "600";
          user = username;
          group = "root";
          age = "-";
          argument = "-";
        }
      ))
    ];

    custom.nixos.behavior.impermanence.paths = [
      { path = "/var/lib/fprint"; origin = "local"; }
    ];
  };
}
