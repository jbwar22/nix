{ config, clib, ... }:

let
  inherit (clib)
  ageOrNull;
in{
  config = {
    home.stateVersion = "24.05";

    custom.home = {
      suites = {
        gaming.enable = true;
        pc.enable = true;
        workstation.enable = true;
      };

      behavior = {
        xdg.defaultBrowser = "firefox.desktop";
        impermanence = {
          enable = true;
        };
        bulk-link.enable = true;
        default-audio = {
          default-routes = ''
            alsa_card.pci-0000_09_00.4:output:analog-output-lineout={"channelMap":["FL", "FR"], "mute":false, "latencyOffsetNsec":0, "channelVolumes":[0.125000, 0.125000]}
          '';
          default-nodes = ''
            default.configured.audio.sink=alsa_output.pci-0000_09_00.4.analog-stereo
            default.configured.audio.sink.0=alsa_output.usb-Universal_Audio_Volt_176_21502038005257-00.analog-stereo
          '';
        };
        secrets = {
          secretsDir = "/run/user/1000/agenix";
          keyPath = "${config.home.homeDirectory}/.ssh/id_rsa";
        };
      };

      programs = {
        gammastep.strength = 4200;
        firefox.usePackage = true;
        virt-manager.enable = true;
        bash.hostcolor = "\\033[38;5;140m";
        bash.sourcedFiles = [ "/home/jackson/documents/scripts/monstrorc" ];
        mavica-ingest.enable = true;
        osu.enable = true;
        quickshell = {
          enable = true;
          brightnessWidget = true;
        };
        rpcs3.enable = true;
      };

      services = {
        shairport = {
          enable = true;
          port = 5001;
        };

        rclone = {
          enable = true;
          logDir = "~/documents/log/rclone";
          timeFile = "~/bulk/data/rclone/timefile.txt";
          configs = {
            dh5exd2a = {
              # oncalendar = "*-*-* 05:00:00";
              rcloneargs = ageOrNull config "rclone-dh5exd2a-args";
              rcloneconf = ageOrNull config "rclone-the-forsaken-conf";
            };
            ay5efs34 = {
              # oncalendar = "*-*-* 05:01:00";
              rcloneargs = ageOrNull config "rclone-ay5efs34-args";
              rcloneconf = ageOrNull config "rclone-the-forsaken-conf";
            };
          };
        };
      };

      opts = {
        screens = {
          "ASUSTek COMPUTER INC VG278 J8LMQS104073" = {
            sway = {
              position = "0 0";
              adaptive_sync = "off";
            };
          };
          "ASUSTek COMPUTER INC VG27AQL1A S1LMQS102258" = {
            sway = {
              position = "1920 0";
              adaptive_sync = "off";
              transform = "0";
            };
            specialisations = {
              vert.sway = {
                transform = "90";
                position = "1920 -740";
              };
            };
          };
          "BNQ BenQ GW2780 V1J07047SL0" = {
            sway = {
              position = "4480 0";
            };
            specialisations = {
              vert.sway = {
                position = "3360 0";
              };
            };
          };
        };
        wallpaper.dir = "/home/${config.home.username}/pictures/wallpapers/active";
        colorscheme = import ./colorscheme.nix;
      };
    };
  };
}
