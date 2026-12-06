# Renames from the v1 option names. Each old option still works and emits a
# warning that names its replacement. Assigning a package to `models` still
# works through a coercion in options.nix that warns; see docs/MIGRATION.md.
{
  config,
  lib,
  options,
  ...
}:
let
  cfg = config.programs.openwhispr;
  legacyOptionPaths = [
    options.programs.openwhispr.autoStart
    options.programs.openwhispr.modelBootstrap
    options.programs.openwhispr.localTranscriptionProvider
    options.programs.openwhispr.whisperModel
    options.programs.openwhispr.parakeetModel
    options.programs.openwhispr.transcription.url
    options.programs.openwhispr.transcription.model
  ];
  legacyRendererSettings = lib.filterAttrs (
    name: _: builtins.match "[A-Z_][A-Z0-9_]*" name == null
  ) cfg.settings;
  usesV1OptionPaths =
    builtins.any (option: option.isDefined) legacyOptionPaths || legacyRendererSettings != { };
  bootstrapExplicit =
    options.programs.openwhispr.modelBootstrap.isDefined
    || builtins.any (
      definition: builtins.isAttrs definition.value && definition.value ? bootstrap
    ) options.programs.openwhispr.models.definitionsWithLocations;
  autostartDefaultApplies =
    options.programs.openwhispr.autostart.enable.highestPrio == (lib.mkOptionDefault null).priority;
  defaultWarnings = lib.optionals (cfg.enable && usesV1OptionPaths) (
    lib.optional (!bootstrapExplicit)
      "V1 configurations defaulted modelBootstrap to false; programs.openwhispr.models.bootstrap now defaults to true. Set programs.openwhispr.models.bootstrap = false to keep the v1 default."
    ++ lib.optional autostartDefaultApplies "V1 configurations defaulted autoStart to false; programs.openwhispr.autostart.enable now defaults to true. Set programs.openwhispr.autostart.enable = false to keep the v1 default."
  );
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
    warnings =
      defaultWarnings
      ++ lib.optional (legacyRendererSettings != { }) (
        "Renderer keys in programs.openwhispr.settings are deprecated; move them to "
        + "programs.openwhispr.rendererSettings. They remain active for compatibility."
      );
    programs.openwhispr.rendererSettings = lib.mkDefault legacyRendererSettings;
  };
}
