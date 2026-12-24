{ lib, clib, ns, ... }:

let
  inherit (ns)
  cfg
  opt;
  inherit (lib)
  mapAttrsToList
  mkOption;
  inherit (lib.types)
  attrsOf
  nullOr
  str
  submodule;
  inherit (clib)
  mkEnumOption
  mkStrOption;
in {
  options = opt (mkOption {
    description = "tmp file definitions";
    type = attrsOf (submodule {
      options = {
        type = mkEnumOption "Type" [
          "f"  "f+" "w"  "w+" "d"  "D"  "e"  "v"  "q"  "Q"  "p"  "p+" "L"  "L+" "c"  "c+" "b"  "b+"
          "C"  "C+" "x"  "X"  "r"  "R"  "z"  "Z"  "t"  "T"  "h"  "H"  "a"  "a+" "A"  "A+"
        ];
        path = mkStrOption "Path";
        mode = mkStrOption "Mode";
        user = mkStrOption "User";
        group = mkStrOption "Group";
        age = mkStrOption "Group";
        argument = mkOption {
          type = nullOr str;
          description = "Group";
        };
      };
    });
    default = {};
  });

  config = {
    systemd.user.tmpfiles.rules = mapAttrsToList (_: f:
      let
        arg = if f.argument == null then "" else " ${f.argument}";
      in
        "${f.type} ${f.path} ${f.mode} ${f.user} ${f.group} ${f.age}${arg}"
    ) cfg;
  };
}
