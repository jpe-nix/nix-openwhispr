# Renames from the v1 option names. Each old option still works and emits a
# warning that names its replacement. Assigning a package to `models` still
# works through a coercion in options.nix that warns; see docs/MIGRATION.md.
{
  config,
  lib,
  ...
}:
let
  cfg = config.programs.openwhispr;
  legacyRendererSettings = lib.filterAttrs (
    name: _: builtins.match "[A-Z_][A-Z0-9_]*" name == null
  ) cfg.settings;
in
{
  imports = [
    (lib.mkRenamedOptionModule
      [ "programs" "openwhispr" "autoStart" ]
      [ "programs" "openwhispr" "autostart" "enable" ]
    )
    (lib.mkRenamedOptionModule
      [ "programs" "openwhispr" "modelBootstrap" ]
      [ "programs" "openwhispr" "models" "bootstrap" ]
    )
    (lib.mkRenamedOptionModule
      [ "programs" "openwhispr" "localTranscriptionProvider" ]
      [ "programs" "openwhispr" "transcription" "provider" ]
    )
    (lib.mkRenamedOptionModule
      [ "programs" "openwhispr" "whisperModel" ]
      [ "programs" "openwhispr" "transcription" "whisperModel" ]
    )
    (lib.mkRenamedOptionModule
      [ "programs" "openwhispr" "parakeetModel" ]
      [ "programs" "openwhispr" "transcription" "parakeetModel" ]
    )
    (lib.mkRenamedOptionModule
      [ "programs" "openwhispr" "transcription" "url" ]
      [ "programs" "openwhispr" "transcription" "endpoint" "url" ]
    )
    (lib.mkRenamedOptionModule
      [ "programs" "openwhispr" "transcription" "model" ]
      [ "programs" "openwhispr" "transcription" "endpoint" "model" ]
    )
  ];

  config = {
    warnings = lib.optional (legacyRendererSettings != { }) (
      "Renderer keys in programs.openwhispr.settings are deprecated; move them to "
      + "programs.openwhispr.rendererSettings. They remain active for compatibility."
    );
    programs.openwhispr.rendererSettings = lib.mapAttrs (_: lib.mkDefault) legacyRendererSettings;
  };
}
