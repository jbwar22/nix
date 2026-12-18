{ pkgs, ns, ... }:

ns.enable {
  programs.fastfetch = {
    enable = true;
    settings = {
      logo = {
        type = "file";

        source = let
          rev = "3be6d1d";
        in pkgs.stdenvNoCC.mkDerivation {
          pname = "fastfetch-nix-logo";
          version = rev;
          src = pkgs.fetchFromGitHub {
            owner = "4DBug";
            repo = "nix-ansi";
            inherit rev;
            hash = "sha256-QmoyLTDZu7gmkmU25FX6eNZfqqdYoqPaWGJnsSC+kg4=";
          };
          installPhase = ''
            runHook preInstall
            echo > $out                       # add space at top
            sed -e 's/^/  /' nix.txt >> $out  # add 2 spaces to left of each line
            runHook postInstall
          '';
        };
      };
      modules = [
        "title"

        "separator"

        "os"
        "kernel"

        "separator"

        "host"
        "cpu"
        "gpu"
        "memory"
        "physicalmemory"
        "display"
        "battery"
        # "disk"

        "separator"

        "wm"
        "cursor"
        "terminal"
        "shell"

        "separator"

        "uptime"
        "packages"

        "break"

        "colors"
      ];
    };
  };
}
