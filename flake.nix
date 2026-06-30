{
  description = "Unofficial Microsoft Defender Advanced Threat Protection Nix flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
  };

  outputs = inputs@{ self, nixpkgs, flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" ];

      flake = {
        nixosModules = rec {
          default = mdatp;
          mdatp = import ./nixos;
        };

        overlays = {
          default = import ./overlay.nix;
        };

        nixosConfigurations.testing = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          modules = [
            self.nixosModules.mdatp
            ({ pkgs, lib, ... }: {
              boot.isContainer = true; # stop nix flake check complaining about missing root fs
              documentation.nixos.enable = false; # skip generating nixos docs
              virtualisation.vmVariant = {
                boot.isContainer = lib.mkForce false; # let vm variant create a virtual disk
                virtualisation.graphics = false; # connect serial console to terminal
              };
              users.users.root.initialPassword = "test";
              services.mdatp = {
                enable = true;
              };
            })
          ];
        };
      };

      perSystem = { config, pkgs, system, ... }: {
        _module.args.pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [ self.overlays.default ];
        };

        packages = rec {
          mdatp = pkgs.callPackage ./package.nix { };
          default = mdatp;
        };

        checks = {
          mdatpNixosTest = pkgs.callPackage ./nixos/tests.nix { inherit self; };
        };
      };
    };
}
