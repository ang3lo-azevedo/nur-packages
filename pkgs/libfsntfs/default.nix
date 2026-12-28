{
  stdenv,
  callPackage,
  pkg-config,
}:
let
  sources = callPackage ../../_sources/generated.nix { };
in
stdenv.mkDerivation {
  inherit (sources.libfsntfs) pname version src;

  nativeBuildInputs = [ pkg-config ];
}
