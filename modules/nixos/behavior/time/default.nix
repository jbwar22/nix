{ config, lib, clib, pkgs, ns, ... }:

let
  inherit (lib)
  mkIf;
  inherit (pkgs)
  writeShellScriptBin;
in ns.enable (let
  null-tz = config.time.timeZone == null;
  imper-e = config.custom.nixos.behavior.impermanence.enable;
in {
  services.ntp.enable = true;
  time.timeZone = config.custom.nixos.opts.secrets.timeZone;

  custom.nixos.behavior.impermanence.paths = mkIf null-tz [
    { path = "/etc/localtime"; origin = "local"; copyFile = true; }
  ];

  # timedatectl complains when /etc/localtime is a bind mount or otherwise can't be overwritten
  # as a fix, we only care about the bind mount at boot. As long as both are updated it's fine
  environment.systemPackages = mkIf null-tz (clib.mkIfElse imper-e [(writeShellScriptBin "set-timezone" ''
      sudo timedatectl set-timezone $1
      sudo cp -P /etc/localtime /persist/local/root/etc/localtime
  '')] [(writeShellScriptBin "set-timezone" ''
      sudo timedatectl set-timezone $1
  '')]);
})
