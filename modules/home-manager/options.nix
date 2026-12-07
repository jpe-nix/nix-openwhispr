# Typed options under programs.openwhispr. Every option names its environment
# variable or launchd/systemd effect in its description.
{ self }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    literalExpression
    mkEnableOption
    mkOption
    types
    ;
  # mkPackageOption looks the default up in this set, so the module works
  # without the overlay applied.
  flakePackages = self.packages.${pkgs.stdenv.hostPlatform.system};
  pkgsText = "nix-openwhispr.packages.\${system}";
  keyValue = pkgs.formats.keyValue { };
  rendererSettings = import ../settings.nix { inherit lib pkgs; };
  endpointType = types.submodule {
    options = {
      url = mkOption {
        type = types.str;
        example = "http://127.0.0.1:4100/v1";
        description = "Base URL of an OpenAI-compatible server.";
      };
      model = mkOption {
        type = types.str;
        description = "Model name served by the endpoint.";
      };
    };
  };
  actionType = types.submodule {
    options = {
      kind = mkOption {
        type = types.enum [
          "action"
          "template"
        ];
        default = "action";
        description = "Kind of the action row in the application database.";
      };
      description = mkOption {
        type = types.str;
        default = "";
        description = "Short description shown with the action.";
      };
      icon = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "notes";
        description = "Icon name. Null uses the application default.";
      };
      prompt = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Prompt text. Set exactly one of prompt or promptFile.";
      };
      promptFile = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Absolute runtime path to a prompt file, read during activation.";
      };
    };
  };
  # Each apiKeyFiles field maps to <NAME>_API_KEY, e.g. openai -> OPENAI_API_KEY.
  apiKeyNames = [
    "openai"
    "anthropic"
    "gemini"
    "groq"
    "mistral"
    "tinfoil"
  ];
in
{
  options.programs.openwhispr = {
    enable = mkEnableOption "OpenWhispr";

    version = mkOption {
      type = types.str;
      default = "latest";
      description = "Upstream OpenWhispr version, or latest for the release in release.json.";
    };

    package = mkOption {
      type = types.package;
      default = flakePackages.openwhispr.override {
        inherit (config.programs.openwhispr) version;
      };
      defaultText = literalExpression "nix-openwhispr.packages.\${system}.default";
      example = literalExpression "pkgs.openwhispr";
      description = "OpenWhispr application package.";
    };

    # The previous module took a package here. A package is still accepted: it
    # becomes models.package, and evaluation prints a warning naming the new path.
    models = mkOption {
      type =
        types.coercedTo types.package
          (
            package:
            lib.warn
              "programs.openwhispr.models takes a submodule now; set programs.openwhispr.models.package instead of assigning a package (see docs/MIGRATION.md)."
              { inherit package; }
          )
          (
            types.submodule {
              options = {
                package = lib.mkPackageOption flakePackages "models" {
                  inherit pkgsText;
                  example = literalExpression "pkgs.openwhispr-models";
                  extraDescription = "Hash-pinned local models linked into the upstream cache layout.";
                };

                bootstrap = mkOption {
                  type = types.bool;
                  default = false;
                  example = false;
                  description = "Link the pinned Whisper, diarization, and semantic-search models into ~/.cache/openwhispr.";
                };
              };
            }
          );
      default = { };
      example = {
        bootstrap = false;
      };
      description = "Local model bootstrap: the pinned models package and whether to link it.";
    };

    autostart.enable = mkOption {
      type = types.bool;
      default = false;
      example = false;
      description = "Start OpenWhispr at login: a launchd agent on Darwin, a systemd user service on Linux.";
    };

    transcription = {
      endpoint = mkOption {
        type = types.nullOr endpointType;
        default = null;
        description = "Self-hosted OpenAI-compatible speech-to-text endpoint; selects it in the app when set.";
      };

      provider = mkOption {
        type = types.enum [
          "whisper"
          "parakeet"
        ];
        default = "whisper";
        example = "parakeet";
        description = "Local engine pre-warmed at startup. Sets LOCAL_TRANSCRIPTION_PROVIDER.";
      };

      whisperModel = mkOption {
        type = types.str;
        default = "base";
        example = "small";
        description = "Pinned Whisper model pre-warmed for local transcription. Sets LOCAL_WHISPER_MODEL.";
      };

      parakeetModel = mkOption {
        type = types.str;
        default = "parakeet-tdt-0.6b-v3";
        example = "parakeet-tdt-0.6b-v3";
        description = "Parakeet model pre-warmed when transcription.provider is parakeet. Sets PARAKEET_MODEL.";
      };
    };

    language = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "en";
      description = "Transcription language code. Sets LANGUAGE; null leaves automatic detection.";
    };

    uiLanguage = mkOption {
      type = types.enum [
        "en"
        "es"
        "fr"
        "de"
        "pt"
        "it"
      ];
      default = "en";
      example = "de";
      description = "Interface language. Sets UI_LANGUAGE.";
    };

    logLevel = mkOption {
      type = types.nullOr (
        types.enum [
          "error"
          "warn"
          "info"
          "debug"
        ]
      );
      default = null;
      example = "debug";
      description = "Log level. Sets OPENWHISPR_LOG_LEVEL; null keeps the application default.";
    };

    endpoints = {
      authUrl = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "https://auth.example.com";
        description = "Self-hosted auth server URL. Sets VITE_AUTH_URL; null keeps the upstream default.";
      };

      apiUrl = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "https://api.example.com";
        description = "OpenWhispr API URL. Sets VITE_OPENWHISPR_API_URL; null keeps the upstream default.";
      };
    };

    inference = lib.genAttrs (builtins.attrNames rendererSettings.scopePrefixes) (
      scope:
      mkOption {
        type = types.nullOr endpointType;
        default = null;
        description = "Self-hosted OpenAI-compatible endpoint for the ${scope} scope.";
      }
    );

    notesDirectory = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/Users/alice/notes/openwhispr";
      description = "Absolute directory for notes when Save notes as files is enabled.";
    };

    openaiBaseUrl = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "http://localhost:4000/v1";
      description = "Base URL for an OpenAI-compatible endpoint. Sets OPENAI_BASE_URL.";
    };

    launchdLabel = mkOption {
      type = types.str;
      default = "com.dryvist.nix-openwhispr";
      description = "Label for the macOS login agent.";
    };

    apiKeyFiles = mkOption {
      type = types.submodule {
        options = lib.genAttrs apiKeyNames (
          name:
          mkOption {
            type = types.nullOr types.str;
            default = null;
            example = "/run/secrets/${name}";
            description = "Absolute path to a file holding the ${lib.toUpper name}_API_KEY value. The file is read when OpenWhispr starts; its contents never enter the Nix store.";
          }
        );
      };
      default = { };
      example = {
        openai = "/run/secrets/openai";
      };
      description = "Paths to files holding provider API keys. Only the paths are stored in the Nix store.";
    };

    settings = mkOption {
      inherit (keyValue) type;
      default = { };
      example = {
        WHISPER_MODEL = "whisper-1";
      };
      description = "Non-secret environment variables for settings without a typed option. Only uppercase environment-variable names are exported; other names retain the v1 renderer-setting behavior and are not exported. Typed options win when both set the same name. Values are stored in the Nix store; never put secrets here.";
    };

    environment = mkOption {
      type = types.attrsOf types.str;
      default = { };
      example = {
        DEBUG = "true";
      };
      description = "Additional non-secret environment values retained for compatibility; settings is the preferred option.";
    };

    rendererSettings = mkOption {
      type = types.attrsOf types.str;
      default = { };
      example = {
        cleanupReasoningEffort = "low";
      };
      description = "OpenWhispr renderer localStorage keys and string values written during activation. Values are stored in the Nix store; never put secrets here.";
    };

    folders = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [
        "Meetings"
        "Clients"
      ];
      description = "Folder names to ensure in the application's private space.";
    };

    dictionary = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "Acme Corp" ];
      description = "Words to ensure in the custom dictionary.";
    };

    dictionaryFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/Users/alice/.config/openwhispr/dictionary.txt";
      description = "Absolute runtime path to a dictionary file read during activation.";
    };

    actions = mkOption {
      type = types.attrsOf actionType;
      default = { };
      example = {
        "Summarize meeting" = {
          icon = "notes";
          prompt = "Summarize the meeting in three bullets.";
        };
      };
      description = "Actions and templates to ensure in the application database, keyed by name.";
    };
  };
}
