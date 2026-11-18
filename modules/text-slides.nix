{ config, lib, pkgs, ... }:

let
  srcDir = "${config.xdg.dataHome}/text-slides";
  ghcupBin = "${config.home.homeDirectory}/.ghcup/bin";
  ghc = "${ghcupBin}/ghc";

  libs = [ pkgs.gmp pkgs.zlib pkgs.ncurses ];
  libFlags = lib.concatMapStringsSep " "
    (p: "--extra-lib-dirs=${lib.getLib p}/lib --extra-include-dirs=${lib.getDev p}/include") libs;
  libPath = lib.makeLibraryPath libs;
  ldFlags = lib.concatMapStringsSep " " (p: "-L${lib.getLib p}/lib -rpath ${lib.getLib p}/lib") libs;
  incFlags = lib.concatMapStringsSep " " (p: "-isystem ${lib.getDev p}/include") libs;
in
{
  home.packages = with pkgs; [
    pandoc
    pdftk
    curl
  ];

  # Run after installHaskellTools so GHCup has installed GHC and Stack.
  home.activation.textSlides =
    lib.hm.dag.entryAfter [ "installHaskellTools" ] ''
      export PATH="${ghcupBin}:${lib.makeBinPath [
        pkgs.git pkgs.gcc pkgs.gnumake pkgs.perl pkgs.gawk
        pkgs.gnutar pkgs.gzip pkgs.bzip2 pkgs.xz pkgs.curl pkgs.pkg-config
      ]}:$PATH:/usr/bin"

      export LIBRARY_PATH="${libPath}:''${LIBRARY_PATH:-}"
      export NIX_LDFLAGS="${ldFlags} ''${NIX_LDFLAGS:-}"
      export NIX_CFLAGS_COMPILE="${incFlags} ''${NIX_CFLAGS_COMPILE:-}"

      if [ ! -d "${srcDir}/.git" ]; then
        run mkdir -p "$(dirname "${srcDir}")"
        run git clone https://github.com/skogsbaer/text-slides "${srcDir}" \
          || echo "text-slides: clone failed"
      else
        run git -C "${srcDir}" pull --ff-only \
          || echo "text-slides: pull failed, keeping current version"
      fi

      if [ -d "${srcDir}" ]; then
        (
          cd "${srcDir}"
          ghc_ver="$("${ghc}" --numeric-version)"
          echo "PATH=$PATH"
          command -v curl || true
          run stack install --system-ghc --no-install-ghc --compiler "ghc-$ghc_ver" ${libFlags}
        ) || echo "text-slides: build failed"
      fi
    '';
}
