# Applies configured notes and app data during Home Manager activation.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.openwhispr;
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
  appData = import ../app-data.nix { inherit lib pkgs; };
  actionList = lib.mapAttrsToList (name: action: action // { inherit name; }) cfg.actions;
  hasAppData =
    cfg.folders != [ ] || cfg.dictionary != [ ] || cfg.dictionaryFile != null || cfg.actions != { };
  appDataApply = appData.mkApply {
    inherit (cfg) folders dictionary dictionaryFile;
    actions = actionList;
  };
  appDatabase = "${config.home.homeDirectory}/Library/Application Support/open-whispr/transcriptions.db";
in
{
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.notesDirectory == null || lib.hasPrefix "/" cfg.notesDirectory;
        message = "programs.openwhispr.notesDirectory must be an absolute path.";
      }
      {
        assertion = lib.all (name: name != "") cfg.folders;
        message = "programs.openwhispr.folders entries must not be empty.";
      }
      {
        assertion = lib.all (word: word != "") cfg.dictionary;
        message = "programs.openwhispr.dictionary entries must not be empty.";
      }
      {
        assertion = cfg.dictionaryFile == null || lib.hasPrefix "/" cfg.dictionaryFile;
        message = "programs.openwhispr.dictionaryFile must be an absolute path.";
      }
      {
        assertion = lib.all (action: action.name != "") actionList;
        message = "programs.openwhispr.actions names must not be empty.";
      }
      {
        assertion = lib.all (action: (action.prompt == null) != (action.promptFile == null)) actionList;
        message = "Each programs.openwhispr.actions entry must set exactly one of prompt or promptFile.";
      }
      {
        assertion = lib.all (
          action: action.promptFile == null || lib.hasPrefix "/" action.promptFile
        ) actionList;
        message = "programs.openwhispr.actions.<name>.promptFile must be an absolute path.";
      }
      {
        assertion = isDarwin || (!hasAppData && cfg.notesDirectory == null);
        message = "programs.openwhispr notesDirectory, folders, dictionary, dictionaryFile, and actions are supported on macOS only.";
      }
    ];

    home.file = lib.mkIf (isDarwin && cfg.notesDirectory != null) {
      "Library/Application Support/open-whispr/notes".source =
        config.lib.file.mkOutOfStoreSymlink cfg.notesDirectory;
    };

    home.activation = lib.mkIf (isDarwin && hasAppData) {
      openwhisprAppData = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${appDataApply}/bin/openwhispr-apply-app-data ${lib.escapeShellArg appDatabase}
      '';
    };
  };
}
