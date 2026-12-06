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
  settings =
    rendererSettings.mkInferenceSettings {
      scopes = cfg.inference;
      transcription = cfg.transcription.endpoint;
    }
    // cfg.rendererSettings;
  settingsApply = rendererSettings.mkApply { inherit settings; };
  settingsStore = "${config.home.homeDirectory}/Library/Application Support/open-whispr/Local Storage/leveldb";
in
{
  config = lib.mkIf (cfg.enable && settings != { }) {
    assertions = [
      {
        assertion = pkgs.stdenv.isDarwin;
        message = "programs.openwhispr.inference, transcription.endpoint, and rendererSettings are supported on macOS only.";
      }
    ];

    home.activation.openwhisprSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run ${settingsApply}/bin/openwhispr-apply-settings ${lib.escapeShellArg settingsStore}
    '';
  };
}
