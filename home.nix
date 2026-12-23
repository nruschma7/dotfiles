{ ... }:

{
  imports = [
    ./modules/cargo.nix
    ./modules/dotnet.nix
    ./modules/nodejs.nix
    ./modules/copilot-cli.nix
    ./modules/angular-cli.nix
    ./modules/python.nix
    ./modules/tmux.nix
    ./modules/starship.nix
    ./modules/texlive.nix
    ./modules/haskell.nix
    ./modules/text-slides.nix
    ./modules/mermaidjs.nix
    ./modules/neovim.nix
  ];

  home.stateVersion = "26.05";

  programs.home-manager.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
