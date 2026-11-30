{ ns, ...}:

ns.enable {
  # Configured for BX1500M
  services.apcupsd = {
    enable = true;
    # see apcupsd.conf(5)
    configText = ''
      UPSTYPE usb
      NISIP 127.0.0.1
      BATTERYLEVEL 10
      MINUTES 5
    '';
  };
}
