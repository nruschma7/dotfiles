{ config, lib, ... }:

{
  programs.bash.enable = true;
  programs.bash.bashrcExtra = ''
    export PATH="${lib.concatStringsSep ":" config.home.sessionPath}''${PATH:+:}$PATH"
  '';
}
