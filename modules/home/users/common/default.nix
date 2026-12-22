{ inputs, lib, config, osConfig, ... }:

{
  imports = [
    inputs.agenix.homeManagerModules.default
    inputs.impermanence-subvolumes.homeManagerModules.impermanence-subvolumes
    ../../../common
    ../..
  ];

  config = {
    custom.common = lib.mkIf (osConfig != false) osConfig.custom.common;
    home.homeDirectory = lib.mkDefault "/home/${config.home.username}";
  };
}
