upsName: let
  optionOrDefault = options: key: default: if options?${key} then options.${key} else default;
  mkEvent = options: builtins.mapAttrs (optionName: default: optionOrDefault options optionName default) {
    wallMessage = null;
    conditionalWallMessage = null;
    conditionalCommands = null;
    extraActions = false;
    subsequentActions = false;
    deprecated = false;
  };
in {
  # see apccontrol(8)
  annoyme = mkEvent {
    wallMessage = "Power problems with UPS ${upsName}. Please logoff.";
  };
  battattach = mkEvent {};
  battdetach = mkEvent {};
  changeme = mkEvent {
    wallMessage = "Emergency! Batteries have failed on UPS ${upsName}. Change them NOW";
  };
  commfailure = mkEvent {
    wallMessage = "Warning communications lost with UPS ${upsName}";
  };
  commok = mkEvent {
    wallMessage = "Communications restored with UPS ${upsName}";
  };
  doreboot = mkEvent {
    wallMessage = "UPS ${upsName} initiating Reboot Sequence";
    extraActions = true;
    deprecated = true;
  };
  doshutdown = mkEvent {
    wallMessage = "UPS ${upsName} initiated Shutdown Sequence";
    extraActions = true;
  };
  emergency = mkEvent {
    wallMessage = "Emergency Shutdown. Possible battery failure on UPS ${upsName}.";
    extraActions = true;
  };
  failing = mkEvent {
    wallMessage = "Battery power exhausted on UPS ${upsName}. Doing shutdown.";
    extraActions = true;
  };
  killpower = mkEvent {
    wallMessage = "Apccontrol doing: apcupsd --killpower on UPS ${upsName}";
    extraActions = true;
  };
  loadlimit = mkEvent {
    wallMessage = "Remaining battery charge below limit on UPS ${upsName}. Doing shutdown.";
    subsequentActions = true;
  };
  mainsback = mkEvent {
    conditionalWallMessage = "Continuing with shutdown.";
    conditionalCommands = commands: ''
      if [ -e /run/apcupsd/powerfail ]; then
        ${commands}
      fi
    '';
  };
  onbattery = mkEvent {
    wallMessage = "Power failure on UPS ${upsName}. Running on batteries.";
  };
  offbattery = mkEvent {
    wallMessage = "Power has returned on UPS ${upsName}...";
  };
  powerout = mkEvent {};
  remotedown = mkEvent {
    wallMessage = "Remote Shutdown. Beginning Shutdown Sequence.";
    subsequentActions = true;
  };
  runlimit = mkEvent {
    wallMessage = "Remaining battery runtime below limit on UPS ${upsName}. Doing shutdown.";
    subsequentActions = true;
  };
  timeout = mkEvent {
    wallMessage = "Battery time limit exceeded on UPS ${upsName}. Doing shutdown.";
    subsequentActions = true;
  };
  startselftest = mkEvent {};
  endselftest = mkEvent {};
}
