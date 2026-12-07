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
          homeDirectory = "/Users/ci";
          stateVersion = "26.05";
        };
        programs.openwhispr = {
          enable = true;
          autostart.enable = true;
          version = "1.11.0";
          notesDirectory = "/Users/ci/notes";
          inference.dictationCleanup = {
            url = "http://127.0.0.1:4100/v1";
            model = "fast";
          };
          transcription.endpoint = {
            url = "http://127.0.0.1:4100/v1";
            model = "speech";
          };
          rendererSettings.cleanupReasoningEffort = "low";
          folders = [ "Meetings" ];
          dictionary = [ "Acme Corp" ];
          dictionaryFile = "/Users/ci/dictionary.txt";
          actions."Summarize meeting" = {
            icon = "notes";
            prompt = "Summarize in three bullets.";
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
in
assert cfg.package.version == "1.11.0";
assert hm.config.home.activation ? openwhisprAppData;
assert hm.config.home.activation ? openwhisprSettings;
assert !(hm.config.home.sessionVariables ? LOCAL_WHISPER_MODEL);
assert hm.config.launchd.agents.openwhispr.config.Label == "com.dryvist.nix-openwhispr";
hm.config.home.activationPackage
