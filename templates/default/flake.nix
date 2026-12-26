{
  description = "Home Manager configuration using nix-openwhispr";

  inputs = {
    nix-openwhispr.url = "github:jpe-nix/nix-openwhispr?ref=v1";
    nixpkgs.follows = "nix-openwhispr/nixpkgs";
    home-manager.follows = "nix-openwhispr/home-manager";
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      nix-openwhispr,
      ...
    }:
    {
      homeConfigurations.default = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.aarch64-darwin;
        modules = [
          nix-openwhispr.homeManagerModules.default
          {
            home = {
              username = "your-username";
              homeDirectory = "/Users/your-username";
              stateVersion = "26.05";
            };
            programs.openwhispr.enable = true;
          }
        ];
      };
    };
}
