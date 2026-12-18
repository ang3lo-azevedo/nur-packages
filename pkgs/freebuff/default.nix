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
    makeWrapper
    ;
in
  stdenvNoCC.mkDerivation {
    pname = "freebuff";
    inherit (sources.freebuff) version src;

    sourceRoot = ".";

    nativeBuildInputs = [makeWrapper];

    dontConfigure = true;
    dontBuild = true;

    # bun executable, patchelf breaks it, so rely on the host's nix-ld to run it
    installPhase = ''
      runHook preInstall
      # freebuff loads tree-sitter.wasm next to its own binary, so keep the pair together
      install -Dm755 freebuff "$out/share/freebuff/freebuff"
      install -Dm644 tree-sitter.wasm "$out/share/freebuff/tree-sitter.wasm"
      makeWrapper "$out/share/freebuff/freebuff" "$out/bin/freebuff"
      runHook postInstall
    '';

    meta = {
      description = "Free AI coding assistant CLI, the Codebuff rebrand";
      homepage = "https://freebuff.com/";
      license = lib.licenses.mit;
      platforms = ["x86_64-linux"];
      mainProgram = "freebuff";
    };
  }
