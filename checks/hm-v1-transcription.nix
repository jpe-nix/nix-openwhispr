{
  pkgs,
  home-manager,
  self,
}:
let
  inherit (pkgs) lib;
  endpoint = {
    url = "http://127.0.0.1:4100/v1";
    model = "speech";
  };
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
            inherit (endpoint) url;
            inherit (endpoint) model;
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
  renamedWarning =
    name: lib.any (warning: lib.hasInfix "transcription.${name}" warning) hm.config.warnings;
in
assert cfg.transcription.endpoint == endpoint;
assert renamedWarning "url";
assert renamedWarning "model";
assert hm.config.home.activation ? openwhisprSettings;
hm.config.home.activationPackage
