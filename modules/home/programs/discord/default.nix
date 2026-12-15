{ lib, pkgs, ns, ... }:

let
  inherit (lib)
  join
  mapAttrsToList;

  flags = {
    "--use-gl" = "egl"; # this appears to be the one that fixes flickering
    "--wayland-text-input-version" = "3";
    "--enable-features" = "VaapiVideoDecoder,VaapiVideoEncoder";
    "--ignore-gpu-blocklist" = true;
    "--enable-gpu-rasterization" = true;
    "--enable-zero-copy" = true;
    "--disable-software-rasterizer" = true;
    "--enable-accelerated-video-decode" = true;
    "--enable-accelerated-mjpeg-decode" = true;
    "--use-vulkan" = true;
  };
  argsList = mapAttrsToList (n: v:
    if (v == true) then n else "${n}=${v}"
  ) flags;
  argsString = join " " argsList;
in ns.enable {
  home.packages = [
    (pkgs.discord.override {
      commandLineArgs = argsString;
    })
  ];
  custom.home.behavior.impermanence.paths = [ ".config/discord" ];
}
