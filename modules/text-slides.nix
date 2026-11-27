{ pkgs, ... }:

{
  home.packages = [
    (pkgs.callPackage ../pkgs/text-slides.nix { })
    pkgs.pandoc
    pkgs.pdftk
  ];
}
