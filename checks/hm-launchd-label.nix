{
  pkgs,
  home-manager,
  self,
}:
let
  label = "com.example.openwhispr-custom";
  hm = home-manager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [
      (import ../modules/home-manager { inherit self; })
      {
        home = {
          username = "ci";
          homeDirectory = "/Users/ci";
          stateVersion = "26.05";
        };
        programs.openwhispr = {
          enable = true;
          launchdLabel = label;
          autostart.enable = true;
        };
        manual = {
          manpages.enable = false;
          json.enable = false;
        };
      }
    ];
  };
in
assert hm.config.launchd.agents.openwhispr.config.Label == label;
hm.config.home.activationPackage
