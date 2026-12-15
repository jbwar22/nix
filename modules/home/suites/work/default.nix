{ ns, ... }:

ns.enable {
  custom.home = {
    programs = {
      noconfig.work.enable = true;
      slack.enable = true;
      gchat.enable = true;
      yaak.enable = true;
      uv.enablePersist = true;
    };
    services = {
      locker.enable = true;
    };
    behavior = {
      work.enable = true;
    };
  };
}
