{ config, lib, clib, ns, pkgs, ... }:

let
  inherit (ns)
  cfg
  ecfg
  eopt;
  inherit (lib)
  mkForce
  mkMerge
  mkEnableOption
  mkIf
  mkOption;
  inherit (lib.types)
  number;
  inherit (clib)
  mkIfElse;
  inherit (pkgs)
  sbctl;

  # path is present if boot is not blessed (even if it becomes blessed after boot)
  # "4a67b082-0a4c-41cf-b6c7-440b29bb8c4f" is the vendor UUID of systemd-boot
  notBlessedPath = "/sys/firmware/efi/efivars/LoaderBootCountPath-4a67b082-0a4c-41cf-b6c7-440b29bb8c4f";
  bootTriesEnabled = (cfg.bootTries != 0);
in {
  options = eopt {
    fixResolution = mkEnableOption "consolemode -> auto";
    secureBoot = mkEnableOption "enable lanzaboote secure boot";
    bootTries = mkOption {
      type = number;
      default = 0;
    };
  };

  config = ecfg (mkMerge [{
    boot = {
      loader = {
        systemd-boot = {
          enable = mkIfElse cfg.secureBoot (mkForce false) true;
          consoleMode = mkIf cfg.fixResolution "auto"; # automatically propagates to lanzaboote
          bootCounting = mkIf bootTriesEnabled {
            enable = true;
            tries = cfg.bootTries;
          };
        };

        efi = {
          canTouchEfiVariables = true;
        };
      };
    };
  } (mkIf cfg.secureBoot {
    boot = {
      lanzaboote = {
        enable = true;
        pkiBundle = "/var/lib/sbctl";
        bootCounting.initialTries = mkIf bootTriesEnabled cfg.bootTries;
      };

    };

    environment.systemPackages = [ sbctl ];

    custom.nixos.behavior.impermanence.paths = [ "/var/lib/sbctl" ];

  }) (mkIf bootTriesEnabled {
    boot.initrd.systemd.services = {
      emergency-initrd-unblessed-reboot = {
        description = "reboot from initrd if we hit emergency and boot is not blessed";
        wantedBy = [ "emergency.target" ];
        unitConfig = {
          ConditionPathExists = notBlessedPath;
          # remove implicit targets that must be met (that are not met in the case of reaching emergency.target)
          DefaultDependencies = false;
        };
        serviceConfig = {
          type = "oneshot";
          ExecStart = "${config.boot.initrd.systemd.package}/bin/systemctl reboot --force";
        };
      };
    };

    systemd.services = {
      emergency-unblessed-reboot = {
        description = "reboot if we hit emergency and boot is not blessed";
        wantedBy = [ "emergency.target" ];
        serviceConfig.type = "oneshot";
        # see comment in initrd service
        unitConfig.DefaultDependencies = false;
        script = ''
          test -e ${notBlessedPath} || { echo "notBlessedPath does not exist. exiting..."; exit 0; }
          systemctl is-active --quiet systemd-bless-boot.service && { echo "boot is blessed. exiting..."; exit 0; }
          echo "unblessed boot failed. rebooting..."
          systemctl reboot
        '';
      };
    };
  })]);
}
