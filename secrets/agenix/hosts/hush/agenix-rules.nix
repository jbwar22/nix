let
  keys = import ./keys.nix;
in {
  "snapserver-shairport-config.age".publicKeys = keys;
  "geolocation.age".publicKeys = keys;
}
