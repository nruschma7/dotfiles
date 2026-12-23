{ pkgs, ... }:

let
  nodejs = pkgs.nodejs_26;
in
{
  home.packages = [
    nodejs
    (pkgs.yarn.override { inherit nodejs; })
  ];
}
