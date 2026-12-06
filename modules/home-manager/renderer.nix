# Applies the app's localStorage settings when OpenWhispr is not running.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.openwhispr;
  rendererSettings = import ../settings.nix { inherit lib pkgs; };
  legacyRendererSettings = lib.filterAttrs (
    name: _: builtins.match "[A-Z_][A-Z0-9_]*" name == null
  ) cfg.settings;
  settings =
    rendererSettings.mkInferenceSettings {
      scopes = cfg.inference;
      transcription = cfg.transcription.endpoint;
    }
    // legacyRendererSettings
    // cfg.rendererSettings;
  settingsApply = rendererSettings.mkApply { inherit settings; };
  settingsStore = "${config.home.homeDirectory}/Library/Application Support/open-whispr/Local Storage/leveldb";
in
{
  options.programs.openwhispr.resolvedRendererSettings = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = settings;
    readOnly = true;
    internal = true;
    description = "Resolved renderer localStorage values written during activation.";
  };

  config = lib.mkMerge [
    {
      warnings = lib.optional (legacyRendererSettings != { }) (
        "Renderer keys in programs.openwhispr.settings are deprecated; move them to "
        + "programs.openwhispr.rendererSettings. They remain active for compatibility."
      );
    }
    (lib.mkIf (cfg.enable && settings != { }) {
      assertions = [
        {
          assertion = pkgs.stdenv.isDarwin;
          message = "programs.openwhispr.inference, transcription.endpoint, and rendererSettings are supported on macOS only.";
        }
      ];

      home.activation.openwhisprSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${settingsApply}/bin/openwhispr-apply-settings ${lib.escapeShellArg settingsStore}
      '';
    })
  ];
}
