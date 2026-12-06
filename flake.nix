{
  description = "Reproducible Nix integration for OpenWhispr on macOS and Linux";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    nix-devenv = {
      url = "github:dryvist/nix-devenv?ref=v0";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        dryvist-github.follows = "dryvist-github";
      };
    };
    dryvist-github = {
      url = "github:dryvist/.github?ref=v1";
      flake = false;
    };
  };

  outputs =
    inputs@{
      self,
      home-manager,
      flake-parts,
      nix-devenv,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "aarch64-darwin"
        "x86_64-darwin"
        "x86_64-linux"
      ];

      imports = [ nix-devenv.flakeModules.nix ];

      flake = {
        overlays.default = final: _prev: {
          openwhispr = final.callPackage ./pkgs/openwhispr { };
          openwhispr-models = final.callPackage ./pkgs/openwhispr-models { };
        };
        homeManagerModules.default = import ./modules/home-manager { inherit self; };
        homeModules.default = self.homeManagerModules.default;
        nixosModules.default = import ./modules/nixos.nix { inherit self; };
        darwinModules.default = import ./modules/darwin.nix { inherit self; };
        templates.default = {
          path = ./templates/default;
          description = "Home Manager configuration using nix-openwhispr";
        };
      };

      perSystem =
        {
          config,
          pkgs,
          ...
        }:
        let
          inherit (pkgs.stdenv.hostPlatform) isDarwin;
          appData = import ./modules/app-data.nix {
            inherit (pkgs) lib;
            inherit pkgs;
          };
          rendererSettings = import ./modules/settings.nix {
            inherit (pkgs) lib;
            inherit pkgs;
          };
          launcher = pkgs.writeShellApplication {
            name = "openwhispr-launch";
            text = ''
              exec /usr/bin/open -na "${config.packages.default}/Applications/OpenWhispr.app" --args "$@"
            '';
          };
          verifier = pkgs.writeShellApplication {
            name = "openwhispr-verify-local";
            runtimeInputs = [
              pkgs.bash
              pkgs.coreutils
            ];
            text = builtins.readFile ./scripts/verify-local.sh;
          };
        in
        {
          packages =
            let
              openwhispr = pkgs.callPackage ./pkgs/openwhispr { };
              models = pkgs.callPackage ./pkgs/openwhispr-models { };
            in
            {
              default = openwhispr;
              inherit models openwhispr;
            };

          apps =
            if isDarwin then
              {
                default = {
                  type = "app";
                  program = "${launcher}/bin/openwhispr-launch";
                };
                verify-local = {
                  type = "app";
                  program = "${verifier}/bin/openwhispr-verify-local";
                };
              }
            else
              {
                default = {
                  type = "app";
                  program = "${config.packages.default}/bin/openwhispr";
                };
              };

          checks = {
            app-data-seed = import ./tests/app-data-seed.nix {
              inherit pkgs appData;
            };
            publication =
              pkgs.runCommand "openwhispr-publication-check"
                {
                  nativeBuildInputs = [ pkgs.ripgrep ];
                }
                ''
                  bash ${self}/scripts/check-publication.sh
                  touch $out
                '';
            hm-defaults = import ./checks/hm-defaults.nix { inherit pkgs home-manager self; };
            hm-v1-compat = import ./checks/hm-v1-compat.nix { inherit pkgs home-manager self; };
            hm-v1-settings = import ./checks/hm-v1-settings.nix { inherit pkgs home-manager self; };
            hm-v1-transcription = import ./checks/hm-v1-transcription.nix { inherit pkgs home-manager self; };
            hm-v1-defaults = import ./checks/hm-v1-defaults.nix { inherit pkgs home-manager self; };
            secrets = import ./checks/secrets.nix { inherit pkgs home-manager self; };
            settings-seed = import ./tests/settings-seed.nix {
              inherit pkgs rendererSettings;
            };
          }
          // pkgs.lib.optionalAttrs (pkgs.stdenv.hostPlatform.system == "x86_64-linux") {
            nixos-vm = import ./checks/nixos-vm.nix { inherit pkgs home-manager self; };
          }
          // pkgs.lib.optionalAttrs isDarwin {
            hm-features = import ./checks/hm-features.nix { inherit pkgs home-manager self; };
            hm-launchd-label = import ./checks/hm-launchd-label.nix { inherit pkgs home-manager self; };
          };

          devShells.default = pkgs.mkShell {
            inputsFrom = [ config.pre-commit.devShell ];
            packages = with pkgs; [
              nixfmt
              statix
              deadnix
              shellcheck
              ripgrep
            ];
          };
        };
    };
}
