let
  keys = import ./keys.nix;
in {
  "shairport-password.age".publicKeys = keys;
  "fcitx5-mozc-user_dictionary.age".publicKeys = keys;
}
