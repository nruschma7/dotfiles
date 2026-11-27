{ pkgs, lib, ... }:

{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;

    extraPackages = with pkgs; [
      git
      gcc
      gnumake
      tree-sitter
      curl

      ripgrep
      fd
      fzf
      lazygit

      unzip
      gzip
      gnutar
      wget

      nodejs
      python3
      luarocks
      lua-language-server

      imagemagick
      ghostscript
      tectonic
    ] ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux  [
      wl-clipboard
      xclip
    ];
  };

  home.packages = [
    pkgs.nerd-fonts.jetbrains-mono
  ];
  fonts.fontconfig.enable = pkgs.stdenv.hostPlatform.isLinux ;

  xdg.configFile."nvim/init.lua".enable = lib.mkForce false;

  xdg.configFile."nvim/lua/plugins/nix-haskell.lua".text = ''
    return {
      {
        "mason-org/mason.nvim",
        opts = { PATH = "append" },
      },
      {
        "neovim/nvim-lspconfig",
        opts = {
          servers = {
            hls = {
              mason = false,
              cmd = { "haskell-language-server-wrapper", "--lsp" },
            },
          },
        },
      },
    }
  '';
}
