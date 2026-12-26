{ inputs, lib, pkgs, ns, ... }:

let
  inherit (ns)
  cfg
  ecfg
  eopt;
  inherit (lib)
  makeBinPath
  mkEnableOption;
in {
  options = eopt {
    brightnessWidget = mkEnableOption "brightness widget";
  };

  config = ecfg {
    programs.quickshell = {
      enable = true;
      systemd.enable = true;
      configs = {
        default = inputs.shell;
      };
    };

    systemd.user.services.quickshell.Service.Environment = [
      "PATH=${
        makeBinPath [
          pkgs.bash
          pkgs.coreutils
          pkgs.jq
          pkgs.procps
          pkgs.sway
          pkgs.sysstat
        ]
      }"
    ];

    xdg.configFile."jbwar22-shell/config.json".text = builtins.toJSON {
      widgets = {
        brightness.enable = cfg.brightnessWidget;
      };
    };
  };
}
