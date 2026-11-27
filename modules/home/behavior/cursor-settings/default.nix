{ config, ns, ... }:

ns.enable (let
  cursorTheme = config.custom.home.opts.cursor.theme;
in {
  gtk = {
    enable = true;
    inherit cursorTheme;
  };

  home.pointerCursor = cursorTheme // {
    enable = true;
    gtk.enable = true;
  };

  home.sessionVariables = {
    XCURSOR_THEME = cursorTheme.name;
    XCURSOR_SIZE = toString cursorTheme.size;
  };
})
