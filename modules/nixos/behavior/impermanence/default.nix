{ config, lib, clib, ns, ... }:

let
  inherit (ns)
  cfg
  ecfg
  eopt;
  inherit (lib)
  attrNames
  genAttrs
  mkDefault
  mkMerge
  mkOption;
  inherit (lib.types)
  anything
  listOf
  str;
  inherit (clib)
  mkStrOption;

  users = config.custom.common.opts.host.users;
  usernames = (attrNames users) ++ [ "root" ];
in {
  options = eopt {
    device = mkStrOption "btrfs device";
    mntOptions = mkOption {
      type = listOf str;
      description = "btrfs mount options";
      default = [];
    };
    subvol = mkStrOption "btrfs subvol";
    paths = mkOption {
      type = listOf anything;
      default = [];
    };
  };
  config = ecfg {
    environment.impermanence-subvolumes = {
      enable = true;
      defaultOrigin = "back";
      devices = [
        {
          inherit (cfg) device mntOptions subvol;
          mntPoint = "/persist";
          snapshotDir = "frozen";
          origins = [
            {
              path = "back/root";
              label = "back";
              subvol = "back";
              snapshot = true;
            }
            {
              path = "local/root";
              label = "local";
              subvol = "local";
            }
          ];
        }
      ];
      paths = mkMerge [
        cfg.paths
        [
          # host key, needed for agenix
          { path = "/etc/ssh"; neededForBoot = true; }
          "/var/lib/nixos"
          "/var/lib/systemd/coredump"
          { path = "/var/log"; origin = "local"; }
        ]
      ];
    };

    # might not be needed
    programs.fuse.userAllowOther = mkDefault true;

    environment.etc."machine-id".source = "/persist/back/other/machine-id";

    users.mutableUsers = mkDefault false;
    users.users = genAttrs usernames (user: {
      hashedPasswordFile = mkDefault "/persist/back/passwords/user/${user}";
    });

    nix.settings.build-dir = "/persist/local/build";

    custom.nixos = {
      # could persist /var/db/sudo/lectured, but meh
      programs.sudo.lecture = mkDefault "never";
      behavior.etc-nixos-symlink.enable = true;
    };
  };
}
