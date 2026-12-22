{ inputs, pkgs, ... }:

{
  imports = [
    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-t480
  ];

  config = {
    custom.nixos = {
      suites = {
        hardware.lenovo-t480.enable = true;

        pc.enable = true;
        laptop.enable = true;
      };

      behavior = {
        systemd-boot.enable = true;
        kernel.default = pkgs.linuxPackages_6_18;
        secrets.keyPath = "/etc/ssh/ssh_host_ed25519_key";
      };

      programs = {
        snapserver.enable = true;
        plymouth.adi1090x-theme = "red_loader";
      };
    };

    networking.hostName = "widow";

    system.stateVersion = "23.11";
  };
}
