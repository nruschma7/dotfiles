{ mkDerivation, aeson, base, base16-bytestring, bytestring
, containers, cryptohash-md5, directory, exceptions, extra
, filepath, heredoc, HTF, language-java, lib, megaparsec
, optparse-applicative, parsec, process, process-extras, QuickCheck
, safe, shake, shell-escape, src, temporary, text, time, transformers
, unix, unordered-containers, vector, yaml
}:
mkDerivation {
  pname = "text-slides";
  version = "0.1";
  inherit src;
  isLibrary = true;
  isExecutable = true;
  enableSeparateDataOutput = true;
  libraryHaskellDepends = [
    aeson base base16-bytestring bytestring containers cryptohash-md5
    directory exceptions extra filepath language-java megaparsec
    optparse-applicative parsec process process-extras QuickCheck safe
    shake shell-escape temporary text time transformers unix
    unordered-containers vector yaml
  ];
  executableHaskellDepends = [ base ];
  testHaskellDepends = [
    aeson base bytestring containers directory extra filepath heredoc
    HTF language-java process safe temporary text transformers vector
  ];
  testToolDepends = [ HTF ];
  homepage = "https://github.com/skogsbaer/text-slides#readme";
  description = "Generate slides from markdown";
  license = lib.licenses.bsd3;
  mainProgram = "text-slides";
}
