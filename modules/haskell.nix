{ config, lib, pkgs, ... }:

let
  ghcupBin = "${config.home.homeDirectory}/.ghcup/bin/ghcup";
in
{
  home.packages = [ pkgs.curl ];

  home.sessionPath = [
    "${config.home.homeDirectory}/.ghcup/bin"
    "${config.home.homeDirectory}/.cabal/bin"
    "${config.home.homeDirectory}/.local/bin"
  ];

  home.activation.installHaskellTools =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      export PATH="${lib.makeBinPath [
        pkgs.glibc.bin
        pkgs.curl
        pkgs.coreutils
        pkgs.gcc
        pkgs.gmp
        pkgs.ncurses
        pkgs.gawk
        pkgs.gnumake
      ]}:${config.home.homeDirectory}/.ghcup/bin:$PATH"

      if [ ! -x "${ghcupBin}" ]; then
        run ${pkgs.bash}/bin/bash -c \
          '${pkgs.curl}/bin/curl --proto "=https" --tlsv1.2 -sSf https://get-ghcup.haskell.org | BOOTSTRAP_HASKELL_NONINTERACTIVE=1 BOOTSTRAP_HASKELL_MINIMAL=1 sh'
      fi

      run ${ghcupBin} install ghc 9.10.3 --set
      run ${ghcupBin} install cabal latest
      run ${ghcupBin} install hls
      run ${ghcupBin} install stack latest
    '';
}
