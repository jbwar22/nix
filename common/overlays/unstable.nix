channels: clib: final: prev: (clib.unstableUntilStableReaches channels {
  # xdg-desktop-portal-wlr = "0.8.4";
}) // {
  discord = channels.unstable.discord; # waiting on PR #602224
}
