{
  description = "Meine Dotfiles";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, ... }:
    let
      forAllSystems = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-darwin" ];

      mkHome = { system, username, homeDirectory, modules }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          modules = [
            ./home.nix
            { home = { inherit username homeDirectory; }; }
          ] ++ modules;
        };
    in {
      packages = forAllSystems (system:
        let pkgs = nixpkgs.legacyPackages.${system};
        in {
          home-manager = home-manager.packages.${system}.home-manager;
          text-slides = pkgs.callPackage ./pkgs/text-slides.nix { };
        });

      devShells = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          hp = pkgs.haskell.packages.ghc910;
          stack = pkgs.symlinkJoin {
            name = "stack-nix";
            paths = [ pkgs.stack ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram $out/bin/stack \
                --add-flags "--no-nix --system-ghc --no-install-ghc"
            '';
          };
        in {
          default = pkgs.mkShell {
            packages = [
              hp.ghc
              hp.haskell-language-server
              hp.cabal-install
              stack
            ];
          };
        });

      homeConfigurations = {
        cachyos = mkHome {
          system = "x86_64-linux";
          username = "ruschi";
          homeDirectory = "/home/ruschi";
          modules = [ ./hosts/cachyos.nix ];
        };

        macos = mkHome {
          system = "aarch64-darwin";
          username = "ruschi";
          homeDirectory = "/Users/ruschi";
          modules = [ ./hosts/macos.nix ];
        };

        wsl = mkHome {
          system = "x86_64-linux";
          username = "ruschi";
          homeDirectory = "/home/ruschi";
          modules = [ ./hosts/wsl.nix ];
        };
      };
    };
}
