lib: let
  inherit (lib)
  any
  attrNames
  attrsToList
  concat
  concatMap
  concatMapAttrs
  concatMapAttrsStringSep
  concatStrings
  elem
  escapeShellArg
  filterAttrs
  foldl'
  functionArgs
  genAttrs
  getAttr
  getAttrFromPath
  hasAttr
  hasSuffix
  head
  imap0
  isInt
  length
  listToAttrs
  mapAttrs
  mapAttrsToList
  mkDefault
  mkEnableOption
  mkIf
  mkMerge
  mkOption
  nameValuePair
  path
  pathExists
  pipe
  readDir
  recursiveUpdate
  removeSuffix
  replaceStrings
  setAttrByPath
  setDefaultModuleLocation
  setFunctionArgs
  splitString
  stringToCharacters
  substring
  tail
  throwIf
  toUpper
  typeOf
  versionAtLeast;
  inherit (lib.types)
  bool
  enum
  nullOr
  str
  submodule
  ;
in rec {
  # enum helpers

  # definition list of enums
  _enums = {
    os = [ "nixos" "debian" ];
    cpu-vendors = [ "intel" "amd" ];
    gpu-vendors = [ "nvidia" "amd" "intel" ];
    namespace = [ "namespace-marker" ];
  };

  # create unique enum strings
  _genEnums = base: proto: if typeOf proto == "set" then (
    mapAttrs (name: value: _genEnums (base + "." + name) value) proto
  ) else (
    listToAttrs (map (name: {
      name = name;
      value = base + "." + name;
    }) proto)
  );

  # final enum obj for use
  enums = _genEnums "" _enums;


  # flake helpers

  flake-helpers = {
    fixHosts = mapAttrs (hostname: host: host // { inherit hostname; });

    forAllHostnames = hosts: genAttrs (attrNames hosts);

    forAllHostUserPairs = pairs: f: listToAttrs (map ({hostname, username}:
      nameValuePair "${username}@${hostname}" (f hostname username)
    ) pairs);

    getNixosHosts = filterAttrs (_name: value: value.os == enums.os.nixos);

    getNonNixosHosts = filterAttrs (_name: value: value.os != enums.os.nixos);

    isNixosHost = host: host.os == enums.os.nixos;

    genHostUserPairs = hosts: concatMap (hostname:
      map (username: { inherit hostname username; }) (attrNames hosts.${hostname}.users)
    ) (attrNames hosts);

    getConfigurationRevisionOverlay = (channel: final: prev: {
      lib = prev.lib.extend (import "${channel}/lib/flake-version-info.nix" channel);
    });
  };


  # namespace helper

  # magic sauce to add extra arguments to a function
  # needed for ns because home-manager seems to check functionArgs when specifying args to modules
  partiallyApplyFormal = innerFunc: extraArgs: let
    innerFuncArgs = functionArgs innerFunc;
    extraArgNames = attrNames extraArgs;
    attrNotInExtraArgNames = (n: v: !(any (x: x == n) extraArgNames));
    outerFuncArgs = filterAttrs attrNotInExtraArgNames innerFuncArgs;
    basicOuterFunc = (outerArgs: innerFunc (outerArgs // extraArgs));
    outerFunc = setFunctionArgs basicOuterFunc outerFuncArgs;
  in outerFunc;

  # generate namespace helpers given config and a path, from which the namespace will be determined
  # example: (in which ./. refers to flakeRoot/modules/home/programs/example)
  # x = mkNsHelpers config ./.;
  # (code annotated with example)
  mkNsHelpers = config: modulePath: let
    modulesRoot = ../modules;
    relativeModulePath = path.removePrefix modulesRoot modulePath;
    customNamespaceList = pipe relativeModulePath [ # "./home/programs/example"
      (splitString "/")                             # [ "." "home" "programs" "example" ]
      tail                                          # [ "home" "programs" "example" ]
      (concat [ "custom" ])                         # [ "custom" "home" "programs" "example" ]
    ];
  in rec {
    cfg = getAttrFromPath customNamespaceList config;   # config.custom.home.programs.example
    opt = setAttrByPath customNamespaceList;            # (val: { custom.home.programs.example = val; })
    ecfg = val: mkIf cfg.enable val;
    eopt = val: opt ({ enable = mkEnableOption "the module ${relativeModulePath}"; } // val);
    enable = body: {
      options = eopt {};
      config = ecfg body;
    };
  };

  # ns import helpers

  augmentNamespaceArg = config: modulePath: setDefaultModuleLocation modulePath (partiallyApplyFormal (import modulePath) {
    ns = mkNsHelpers config modulePath;
  });

  allAugmentNamespaceArg = config: imports: map (imp: augmentNamespaceArg config imp) imports;


  # file helpers

  # get all files and directories in a directory matching predicates on type and name
  # example: import all directories (all must contain default.nix) except "asdf"
  # imports = filterFromDir ./. (type: type == "directory") (name: name != "asdf");
  filterFromDir = dir: typepredicate: filepredicate: pipe dir [
    builtins.readDir
    (filterAttrs (file: type:
      typepredicate type && filepredicate file
    ))
    (mapAttrsToList (file: _: path.append dir file))
  ];
  getDirsFilter = dir: filepredicate: filterFromDir dir (type: type == "directory") filepredicate;
  getDirs = dir: getDirsFilter dir (_: true);
  getFilesFilter = dir: filepredicate: filterFromDir dir (type: type != "directory") filepredicate;
  getFiles = dir: getFilesFilter dir (_: true);

  getDir = dir: mapAttrs (file: type:
    if type == "directory" then getDir (path.append dir file) else type
  ) readDir dir;

  getConfigPath = config: configPath: pipe configPath [
    (path.removePrefix ../.)
    (substring 1 (-1))
    (x: config.custom.common.opts.hardware.configLocation + x)
  ];

  # user helpers

  getAdmins = filterAttrs (_username: user: user.admin);
  getTSOp = users: pipe users [
    getAdmins
    attrNames
    (ns:
      if length ns == 1
      then head ns
      else pipe users [
        getAdmins
        (filterAttrs (_username: user: user.tsop))
        attrNames
        (ns:
          if length ns == 1
          then head ns
          else throw "must have only one admin or only one admin+tsop configured"
        )
      ]
    )
  ];

  # check if a user's home-manager config matches a predicate
  # example: check if javkson has bash enabled
  # isUserPredicate config "jackson" (cfg: cfg.programs.bash.enable)
  isUserPredicate = config: username: predicate: predicate config.home-manager.users.${username};

  # check if (all/any) users in a given list's home-manager config matches a predicate
  # example: check if ANY admin has bash enabled
  # checkHMOptForUsers config (getAdmins config.custom.common.opts.host.users) any (cfg: cfg.programs.bash.enable)
  checkHMOptForUsers = config: users: boolListCheck: predicate: boolListCheck (username:
    isUserPredicate config username predicate
  ) (attrNames users);

  # check if (all/any) users on the host's home-manager config matches a predicate
  # example: check if ALL users have bash enabled
  # checkHMOpt config all (cfg: cfg.programs.bash.enable)
  checkHMOpt = config: boolListCheck: predicate: checkHMOptForUsers config (config.custom.common.opts.host.users) boolListCheck predicate;

  # mkIf any home-manager user passes predicate, then true
  # example: mk true if any home-manager user has bash enabled
  # mkIfAnyHMOpt config (cfg: cfg.programs.bash.enable)
  mkIfAnyHMOpt = config: predicate: mkIf (checkHMOpt config any predicate);

  getHMOptWithUsername = config: getter: users: map (username: getter config.home-manager.users.${username} username) (attrNames users);

  getHMOpt = config: getter: users: getHMOptWithUsername config (c: _: getter c) users;


  # users = setUserGroups config.custom.common.opts.host.users [ "group" ];
  setUserGroups = users: groups: {
    users = mapAttrs (username: user: {
      extraGroups = groups;
    }) users;
  };

  # elem "wheel" (getUserGroups config "jackson")
  getUserGroups = config: user: config.users.users.${user}.extraGroups;

  hasGroup = config: osConfig: group: elem group (getUserGroups osConfig config.home.username);

  getUsersHMPredicate = (config: users: predicate:
    filterAttrs (username: _: isUserPredicate config username predicate) users
  );

  # option helpers

  mkStrOption = description: mkOption {
    inherit description;
    type = str;
  };

  mkEnumOption = description: l: mkOption {
    inherit description;
    type = enum l;
  };

  mkOfSubmoduleOption = description: of: options: mkOption {
    inherit description;
    type = of (submodule {
      inherit options;
    });
  };

  mkSubmoduleOption = description: options: mkOption {
    inherit description;
    type = (submodule {
      inherit options;
    });
  };

  mkDisableOption = name: mkOption {
    default = true;
    example = false;
    description = "Whether to enable ${name}";
    type = bool;
  };

  mkNullOrStrOption = description: mkOption {
    inherit description;
    type = nullOr str;
  };


  # nixvim helpers

  nv = rec {
    mkMap = (key: action: {
      inherit key action;
      options.silent = true;
    });

    mkMapEx = (key: mode: options: action: (mkMap key action) // {
      inherit mode options;
    });
  };


  # secrets helpers

  # ageOrDefault config "geolocation" "0.00:0.00"
  ageOrDefault = (config: file: content:
    if hasAttr file config.age.secrets
    then config.age.secrets.${file}.path
    else builtins.toFile "agedefault-${file}" content
  );

  ageOrNull = (config: file:
    if hasAttr file config.age.secrets
    then config.age.secrets.${file}.path
    else null
  );

  ageOrBust = (config: file:
    if hasAttr file config.age.secrets
    then config.age.secrets.${file}.path
    else throw "age or bust! age secret required: ${file}"
  );

  loadAgeSecretsFromDir = dir: (
    if pathExists dir then (
      pipe (builtins.readDir dir) [
        (filterAttrs (file: type: (type != "directory") && (hasSuffix ".age" file)))
        (concatMapAttrs (file: _: {
          ${removeSuffix ".age" file}.file = dir + "/${file}";
        }))
      ]
    ) else {}
  );


  # math helpers

  # why on earth do I need to write this myself
  pow = lib.fix (self: base: power:
    if power != 0
    then base * (self base (power - 1))
    else 1
  );


  # other helpers

  # capitalize-dashed-string = Capitalize Dashed String
  # mainly for use with hostnames
  capitalizeDashedString = str: pipe str [
    (splitString "-")
    (map (x: pipe x [
      stringToCharacters
      (imap0 (i: c: if i == 0 then toUpper c else c))
      concatStrings
    ]))
    (lib.concatStringsSep " ")
  ];

  # use at own risk, infinite recursion errors that I couldn't figure out
  mapAttrsRecursiveUpdate = generate: attrset: foldl' (accum: x:
    recursiveUpdate accum (generate x.name x.value)
  ) {} (attrsToList attrset);

  mkIfElse = p: yes: no: mkMerge [
    (mkIf p yes)
    (mkIf (!p) no)
  ];

  mkEachDefault = attrs: pipe attrs [
    attrsToList
    (map (x: if typeOf x.value == "set" then {
      name = x.name;
      value = mkEachDefault x.value;
    } else {
      name = x.name;
      value = mkDefault x.value;
    }))
    listToAttrs
  ];

  myMkOutOfStoreSymlink = (pkgs: path:
    pkgs.runCommandLocal path {} "ln -s ${escapeShellArg path} $out"
  );

  wrapWaylandElectron = inputs: pkgs: package: inputs.wrappers.lib.wrapPackage ({ config, wlib, lib, ... }: {
    inherit pkgs package;
    flagSeparator = "=";
    flags = {
      "--wayland-text-input-version" = "3";
    };
  });

  enumerate = l: foldl' (accum: x: accum ++ [{
    index = length accum;
    value = x;
  }]) [] l;

  writeUdevFile = pkgs: dname: num: text: pkgs.writeTextFile rec {
    name = "${dname}-rules";
    destination = "/lib/udev/rules.d/${toString num}-${dname}.rules";
    checkPhase = ''
      ${pkgs.systemd}/bin/udevadm verify $out${destination}
    '';
    inherit text;
  };

  untilReaches = checkPackage: version: usePackage:
    throwIf
      (versionAtLeast checkPackage.version version)
      "version override for ${checkPackage.name} to ${version} has become out of date"
      usePackage;

  untilReachesBatch = checkChannel: useChannel: mapAttrs (name: version: 
    untilReaches (getAttr name checkChannel) version (getAttr name useChannel) 
  );

  unstableUntilStableReaches = channels: untilReachesBatch channels.stable channels.unstable;

  systembusNotify = (pkgs: summary: body:
    "${pkgs.dbus}/bin/dbus-send --system / net.nuetzlich.SystemNotifications.Notify 'string:${summary}' 'string:${body}'"
  );

  # [ { c = "condition"; v = "value"; } ... ] "default"
  conditionChain = conditions: default:
    if conditions == []
    then default
    else let
      h = head conditions;
    in if h.c then h.v else conditionChain (tail conditions) default;

  # escape string for use within single quotes in bash
  escapeSingleQuotes = replaceStrings [ "'" ] [ "'\\''" ];


  # helpers taking nixpkgs utils argument
  utils = utils: {
    mkPamRules = rules: let
      nameToIdx = pipe rules [
        (imap0 (i: rule: nameValuePair rule.name i))
        listToAttrs
      ];
      getIdx = name: throwIf (!(hasAttr name nameToIdx)) "bad jump to ${name}" (getAttr name nameToIdx);
      getControlSubstring = i: n: v: 
        if (isInt v) || (elem v [ "ignore" "bad" "die" "ok" "done" "reset" ])
        then "${n}=${toString v}"
        else let
          jump = (getIdx v) - i - 1;
        in throwIf (jump <= 0) "can't jump to ${v}" "${n}=${toString jump}";
      parseControl = i: control:
        if typeOf control == "string"
        then control
        else "[${concatMapAttrsStringSep " " (getControlSubstring i) control}]";
    in pipe rules [
      (imap0 (i: rule: (removeAttrs rule [ "control" ]) // {
        control = parseControl i rule.control;
      }))
      utils.pam.autoOrderRules
    ];
  };
}
