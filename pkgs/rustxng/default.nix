{
  pkgs,
  callPackage,
  ...
}: let
  sources = callPackage ../../_sources/generated.nix {};
  inherit
    (pkgs)
    lib
    stdenvNoCC
    ;
in
  stdenvNoCC.mkDerivation {
    pname = "rustxng";
    inherit (sources.rustxng) version src;

    # src is the raw release binary, not an archive
    dontUnpack = true;

    # static musl build, so it needs no interpreter patching
    installPhase = ''
      runHook preInstall
      install -Dm755 $src $out/bin/rustxng
      runHook postInstall
    '';

    meta = {
      description = "Self-hosted metasearch and web extraction server in Rust, SearXNG-compatible JSON API";
      homepage = "https://github.com/RustXNG/RustXNG";
      license = lib.licenses.agpl3Plus;
      platforms = ["x86_64-linux"];
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      mainProgram = "rustxng";
    };
  }
