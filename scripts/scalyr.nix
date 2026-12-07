# scalyr-tool: CLI for querying Scalyr/DataSet logs
# https://github.com/scalyr/scalyr-tool
{pkgs}:
pkgs.stdenv.mkDerivation {
  pname = "scalyr";
  version = "0.4.73";

  src = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/scalyr/scalyr-tool/master/scalyr";
    hash = "sha256-Mo91ptRi80ZI0447VMGppSeKPRjAhxV7Cqtva1Lvrfc=";
  };

  dontUnpack = true;

  nativeBuildInputs = [pkgs.makeWrapper];

  installPhase = ''
    mkdir -p $out/bin
    cp $src $out/bin/scalyr
    chmod +x $out/bin/scalyr
    # Upstream used `python`, now `python3`; normalize without doubling the 3.
    sed -i -E '1s|#!/usr/bin/env python3?$|#!/usr/bin/env python3|' $out/bin/scalyr
    wrapProgram $out/bin/scalyr \
      --prefix PATH : ${pkgs.python3}/bin
  '';
}
