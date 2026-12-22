{ inputs, pkgs, ... }:

{
  imports = [
    inputs.nixos-hardware.nixosModules.gigabyte-b550
  ];

  config = {
    custom.nixos = {
      suites = {
        hardware.gigabyte-b550i.enable = true;

        pc.enable = true;
        gaming.enable = true;
      };

      behavior = {
        systemd-boot = {
          enable = true;
          fixResolution = true;
          secureBoot = true;
        };
        impermanence = {
          enable = true;
        };
        virtualisation.enable = true;
        kernel.default = pkgs.linuxPackages_latest;
        wake-on-lan.enable = true;
        vpn-namespace.enable = true;
        openvpn-socks.enable = true;
        pipewire-low-latency.enable = true;
        sound.rnnoise.enable = true;
        tpm.enable = true;
        i2c.enable = true;
        ups = {
          enable = true;
          enableNotifications = true;
        };
        remote-unlock = {
          enable = true;
          authorizedKeys = [ "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDiOojnsKqTIJry1LND86oZe7EsGSJSwyBLK98SF0equ" ];
          encryptedFilesDir = "/persist/back/initrd";
          ethernetKernelModules = [ "r8169" ];
          tpmRegister = "0x81000005";
        };
        secrets.keyPath = "/etc/ssh/ssh_host_ed25519_key";
      };

      programs = {
        plymouth.adi1090x-theme = "rings";
        snapserver.enable = true;
        tailscale.serviceContainer = {
          enable = true;
          volumesRoot = "/home/jackson/documents/docker/tailscale-services";
        };
        # sunshine.enable = true;
      };
    };

    # TODO move this!
    custom.common.opts.hardware.configLocation = "/home/jackson/documents/nixos-config";

    networking.hostName = "monstro";

    system.stateVersion = "24.05";
  };
}
