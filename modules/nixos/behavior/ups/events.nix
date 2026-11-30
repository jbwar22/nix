let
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
    wallMessage = "Power problems please logoff.";
  };
  battattach = mkEvent {};
  battdetach = mkEvent {};
  changeme = mkEvent {
    wallMessage = "Emergency! UPS batteries have failed Change them NOW";
  };
  commfailure = mkEvent {
    wallMessage = "Communications with UPS lost.";
  };
  commok = mkEvent {
    wallMessage = "Communications with UPS restored.";
  };
  doreboot = mkEvent {
    wallMessage = "Beginning Reboot Sequence";
    extraActions = true;
    deprecated = true;
  };
  doshutdown = mkEvent {
    wallMessage = "Beginning Shutdown Sequence";
    extraActions = true;
  };
  emergency = mkEvent {
    wallMessage = "Emergency Shutdown. Possible UPS battery failure.";
    extraActions = true;
  };
  failing = mkEvent {
    wallMessage = "UPS battery power exhausted. Doing shutdown.";
    extraActions = true;
  };
  killpower = mkEvent {
    wallMessage = "UPS now committed to shut down";
    extraActions = true;
  };
  loadlimit = mkEvent {
    wallMessage = "UPS  battery  discharge limit reached. Doing shutdown";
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
    wallMessage = "Power failure. Running on UPS batteries.";
  };
  offbattery = mkEvent {
    wallMessage = "Power has returned...";
  };
  powerout = mkEvent {};
  remotedown = mkEvent {
    wallMessage = "Remote Shutdown. Beginning Shutdown Sequence.";
    subsequentActions = true;
  };
  runlimit = mkEvent {
    wallMessage = "UPS battery runtime percent reached. Doing shutdown.";
    subsequentActions = true;
  };
  timeout = mkEvent {
    wallMessage = "UPS battery runtime limit exceeded. Doing shutdown.";
    subsequentActions = true;
  };
  startselftest = mkEvent {};
  endselftest = mkEvent {};
}
