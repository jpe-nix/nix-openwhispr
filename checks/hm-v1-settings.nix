{
  pkgs,
  home-manager,
  self,
}:
let
  inherit (pkgs) lib;
  hm = home-manager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [
      (import ../modules/home-manager { inherit self; })
      {
        home = {
          username = "ci";
          homeDirectory = if pkgs.stdenv.hostPlatform.isDarwin then "/Users/ci" else "/home/ci";
          stateVersion = "26.05";
        };
        programs.openwhispr = {
          enable = true;
          settings = {
            cleanupReasoningEffort = "low";
            OPENWHISPR_CHANNEL = "production";
          };
          rendererSettings.rendererOnlyKey = "kept";
        };
        manual = {
          manpages.enable = false;
          json.enable = false;
        };
      }
    ];
  };
  cfg = hm.config.programs.openwhispr;
  settingsWarning = lib.any (
    warning:
    lib.hasInfix "programs.openwhispr.settings" warning
    && lib.hasInfix "rendererSettings" warning
    && lib.hasInfix "deprecated" warning
  ) hm.config.warnings;
in
assert hm.config.home.activation ? openwhisprSettings;
assert
  cfg.resolvedRendererSettings == {
    cleanupReasoningEffort = "low";
    rendererOnlyKey = "kept";
  };
assert cfg.resolvedEnvironment.OPENWHISPR_CHANNEL == "production";
assert !(cfg.resolvedEnvironment ? cleanupReasoningEffort);
assert settingsWarning;
hm.config.home.activationPackage
