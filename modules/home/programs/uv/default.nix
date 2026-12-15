{ lib, ns, ... }:

let
  inherit (ns)
  cfg
  opt;
  inherit (lib)
  mkEnableOption
  mkIf;
in {
  options = opt {
    enablePersist = mkEnableOption "persist dirs for uv";
  };
  config = {
    custom.home.behavior.impermanence.paths = mkIf cfg.enablePersist [
      { path = ".cache/uv"; origin = "local"; }
      { path = ".local/share/uv"; origin = "local"; }
    ];
  };
}
