{
  lib,
  rustPlatform,
  callPackage,
}: let
  sources = callPackage ../../_sources/generated.nix {};
in
  rustPlatform.buildRustPackage {
    pname = "sidr";
    version = sources.sidr.version;

    src = sources.sidr.src;

    cargoLock = sources.sidr.cargoLock."Cargo.lock";

    doCheck = false;

    meta = with lib; {
      description = "Search Index Database Reporter";
      homepage = "https://github.com/strozfriedberg/sidr";
      license = licenses.asl20;
      maintainers = [];
      platforms = platforms.all;
    };
  }
