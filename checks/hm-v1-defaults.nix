{
  pkgs,
  home-manager,
  self,
}:
let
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
        };
        manual = {
          manpages.enable = false;
          json.enable = false;
        };
      }
    ];
  };
  cfg = hm.config.programs.openwhispr;
in
assert !cfg.models.bootstrap;
assert !cfg.autostart.enable;
assert hm.config.warnings == [ ];
hm.config.home.activationPackage
