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
          transcription = {
            url = "http://127.0.0.1:4100/v1";
            model = "speech";
          };
        };
        manual = {
          manpages.enable = false;
          json.enable = false;
        };
      }
    ];
  };
  cfg = hm.config.programs.openwhispr;
  defaultWarning =
    path:
    lib.any (
      warning:
      lib.hasInfix "v1" warning
      && lib.hasInfix path warning
      && lib.hasInfix "defaults to true" warning
      && lib.hasInfix "= false" warning
    ) hm.config.warnings;
in
assert cfg.models.bootstrap;
assert cfg.autostart.enable;
assert defaultWarning "models.bootstrap";
assert defaultWarning "autostart.enable";
hm.config.home.activationPackage
