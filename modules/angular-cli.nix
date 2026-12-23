{ config, lib, pkgs, ... }:

let
  npmPrefix = "${config.home.homeDirectory}/.local";
in
{
  home.sessionPath = [ "${npmPrefix}/bin" ];

  home.activation.installAngularCli =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      export PATH="${lib.makeBinPath [ pkgs.nodejs_26 ]}:$PATH"

      if [ ! -x "${npmPrefix}/bin/ng" ]; then
        run ${pkgs.nodejs_26}/bin/npm install --global --prefix "${npmPrefix}" @angular/cli
      fi
    '';
}
