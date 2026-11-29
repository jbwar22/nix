{ config, lib, pkgs, ns, ... }:

let
  inherit (ns)
  cfg
  ecfg
  eopt;
  inherit (lib)
  concatLines
  mkOption
  pipe;
  inherit (lib.types)
  listOf
  oneOf
  path
  str;

  hf = config.custom.home.opts.hostfeatures;
in {
  options = eopt {
    hostcolor = mkOption {
      type = str;
      description = "ansi color for host in PS1";
      default = "\\033[33m";
    };
    sourcedFiles = mkOption {
      type = listOf (oneOf [str path]);
      description = "list of paths to source";
      default = [];
    };
  };
  config = ecfg {
    custom.home.opts.aliases = {
      ll = "ls -hal";
      # rb = "nixos-rebuild switch --sudo";
      rb = "${pkgs.nh}/bin/nh os switch /etc/nixos";
      # rbb = "nixos-rebuild boot --sudo";
      rbb = "${pkgs.nh}/bin/nh os boot /etc/nixos";
      # rbt = "nixos-rebuild test";
      rbt = "${pkgs.nh}/bin/nh os test /etc/nixos";
      # rbbb = "nixos-rebuild build";
      rbbb = "${pkgs.nh}/bin/nh os build /etc/nixos";
      ng = "sudo ${pkgs.nix}/bin/nix-collect-garbage -d";
      ng7 = "sudo ${pkgs.nix}/bin/nix-collect-garbage --delete-older-than 7d";
      gcr = "${pkgs.findutils}/bin/find /nix/var/nix/gcroots/auto | while read root; do ${pkgs.coreutils}/bin/readlink \"$root\"; done | ${pkgs.coreutils}/bin/sort";
    };

    programs.bash = let
      sourcedFiles = pipe cfg.sourcedFiles [
        (map (x: "[[ -f ${x} ]] && source ${x}"))
        concatLines
      ];
    in {
      enable = true;
      enableCompletion = true;
      shellAliases = config.custom.home.opts.aliases;
      bashrcExtra = let
        whiteColor = "\\[\\033[0m\\]";
        redColor = "\\[\\033[38;5;203m\\]";
        userColor = "\\[\\033[38;5;166m\\]";
        userName = "\\u";
        hostColor = "\\[${cfg.hostcolor}\\]";
        hostName = "\\h";
        dir = "\\W";
        historyNumber = "\\!";
      in ''
        if [[ $- == *i* ]]; then # interactive only
          :
          ${sourcedFiles}
        fi

        warning=""

        ${if hf.hasBootTries then ''
          if [ "$(cat /run/unblessed-rollback-check/is-rollback)" = "true" ]; then
            warning="''${warning}R"
          fi
        '' else ""}

        if systemctl is-failed --quiet; then
          warning="''${warning}F"
        fi

        if [ "$warning" != "" ]; then
          warning="[${redColor}''${warning}${whiteColor}] "
        fi

        PS1="''${warning}${userColor}${userName}${whiteColor}@${hostColor}${hostName}${whiteColor}:${dir} ${historyNumber} $ "
      '';
    };

    custom.home.behavior.impermanence.paths = [
      { path = ".bash_history"; file = true; }
    ];
  };
}
