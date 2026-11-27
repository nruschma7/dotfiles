{ lib, fetchFromGitHub, haskellPackages, makeWrapper, pandoc, pdftk, coreutils
, jdk_headless
}:

let
  haskell = haskellPackages.override {
    overrides = self: _super: {
      language-java = self.callPackage
        ({ mkDerivation, alex, array, base, directory, filepath, mtl
         , parsec, pretty, tasty, tasty-hunit, tasty-quickcheck
         }: mkDerivation {
          pname = "language-java";
          version = "0.2.9";
          src = fetchFromGitHub {
            owner = "skogsbaer";
            repo = "language-java";
            rev = "918cb0a5bdd4cd0543ecf27962660f1054e5436e";
            hash = "sha256-B7KQPd5zKInLAfg0R7fT40ZWVH9ixeweblSlMtKwrVw=";
          };
          libraryHaskellDepends = [ array base parsec pretty ];
          libraryToolDepends = [ alex ];
          testHaskellDepends = [
            base directory filepath mtl tasty tasty-hunit tasty-quickcheck
          ];
          homepage = "http://github.com/vincenthz/language-java";
          description = "Java source manipulation";
          license = lib.licenses.bsd3;
        }) { };
    };
  };
in
(haskell.callPackage ./text-slides-cabal.nix {
  src = fetchFromGitHub {
    owner = "skogsbaer";
    repo = "text-slides";
    rev = "ac389d477c6c38ff66036ba1633c2202eb8bb6f0";
    hash = "sha256-cnIQdPAiybG4b/FOrqWz5poFAEt38k7AHV0TLu1zOyc=";
  };
}).overrideAttrs (old: {
  nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ makeWrapper ];
  nativeCheckInputs = (old.nativeCheckInputs or [ ]) ++ [ pandoc jdk_headless ];
  postInstall = (old.postInstall or "") + ''
    wrapProgram "$out/bin/text-slides" \
      --prefix PATH : ${lib.makeBinPath [ pandoc pdftk coreutils ]}
  '';
})
