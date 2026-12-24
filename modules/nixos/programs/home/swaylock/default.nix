{ lib, ns, ... }:

ns.enable {
  security.pam.services.swaylock = {};
  security.polkit.enable = lib.mkDefault true;
  custom.nixos.programs.fprintd.newPamServices = [ "swaylock" ];
}
