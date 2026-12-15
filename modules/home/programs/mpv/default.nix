{ config, lib, clib, pkgs, inputs, ns, ... }:

let
  inherit (ns)
  cfg
  ecfg
  eopt;
  inherit (lib)
  mkEnableOption
  mkIf
  mkMerge;
  inherit (clib)
  mkDisableOption;

  simpleScript = name: version: src: pkgs.stdenvNoCC.mkDerivation {
    inherit src version;
    pname = name;
    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/mpv/scripts
      cp ${name} $out/share/mpv/scripts/
      runHook postInstall
    '';
    passthru.scriptName = name;
  };
in {
  options = eopt {
    compat = mkEnableOption "compatibility";
    downmix = mkDisableOption "add downmix script";
  };

  config = ecfg {
    programs.mpv = {
      enable = true;

      scripts = mkMerge [
        (mkIf cfg.downmix [
          inputs.jbwar22-mpv-scripts.packages.${pkgs.stdenv.hostPlatform.system}.downmix
        ])
        [
          (simpleScript "hold-to-speedup.lua" "3e6d012" (pkgs.fetchFromGitHub {
            owner = "iiiGerardoiii";
            repo = "mpv-hold-to-speedup";
            rev = "3e6d012";
            hash = "sha256-cEAye5M5Tk9MLSM0rtfzfRhxJyz7bjxfVenjDCkRUR4=";
          }))
          (simpleScript "hold-to-reverse.lua" "8175301" (pkgs.fetchFromGitHub {
            owner = "iiiGerardoiii";
            repo = "mpv-hold-to-reverse";
            rev = "8175301";
            hash = "sha256-v04685lnvx+dTBaGURaE4IAmO/rB6PwiwBOfXBrKZEo=";
          }))
        ]
      ];

      config = {
        # screenshot
        screenshot-format = "png";
        screenshot-high-bit-depth = "no";
        # screenshot-png-compression = 8;
        screenshot-directory = "/home/${config.home.username}/pictures/screenshots/mpv";
        screenshot-template = "screenshot-%tY-%tm-%td-%tH:%tM:%tS-%wH:%wM:%wS";


        # general behavior
        keep-open = "yes";
        cursor-autohide = 250;


        # OSD
        osd-level = 1;
        osd-fractions = true;

        osd-font = "Noto Sans Mono";
        osd-font-size = 16;
        osd-color = "#CCFFFFFF";
        osd-border-color = "#DD000000";
        osd-border-size = 2;

        osd-bar = "no";
        osd-bar-align-y = 1;
        osd-bar-h = 2;
        osd-bar-w = 60;


        # video processing
        # deband=yes # enabled by default but disabled for 4K videos, below
        # deband-iterations=4 # deband steps
        # deband-threshold=120 # deband strength
        # deband-range=20 # deband range
        # deband-grain=30 # dynamic grain: set to "0" if using the static grain shader
        # hwdec=auto


        # track selection
        # slang=eng
        # alang=jpn
        # subs-fallback = "defualt";


        # subtitles
        demuxer-mkv-subtitle-preroll = "yes";

        sub-auto = "fuzzy";
        sub-file-paths = [
          "ass"
          "sr"
          "sub"
          "subs"
          "subtitles"
          "Eng-Subtitles"
        ];

        scale = mkIf cfg.compat "bilinear";
        correct-downscaling = mkIf cfg.compat "no";
      };

      profiles = {
        gui = {
          terminal = "no";
          force-window = "yes";
          idle = "once";
        };
      };
    };
  };
}
