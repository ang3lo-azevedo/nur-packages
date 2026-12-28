{
  lib,
  stdenvNoCC,
  callPackage,
  runtimeShell,
}:
let
  src' = (callPackage ../../_sources/generated.nix { }).vodka;
  version = lib.removePrefix "v" src'.version;
in
stdenvNoCC.mkDerivation {
  pname = "vodka";
  inherit version;
  inherit (src') src;

  # the release tarball holds one ready-to-run vodka/ folder
  sourceRoot = "vodka";

  # Keeps it out of CI: GitHub blocks the download (DMCA).
  preferLocalBuild = true;

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    vodka=$out/share/vodka/vodka
    mkdir -p "$vodka"
    cp -r . "$vodka"
    find "$vodka/linux" -name '*.sh' -exec chmod +x {} +

    # a larp fork, so run.sh and setup.sh keep the LARP_ env and take the runtime
    # root to be their own parent, writing under LARP_HOME outside the store. The
    # wrappers only forward, so the game folder stays read-only in the store.
    mkdir -p $out/bin
    for s in run setup; do
      printf '#!${runtimeShell}\nexec %s "$@"\n' "$vodka/linux/$s.sh" > $out/bin/vodka-$s
      chmod +x $out/bin/vodka-$s
    done

    runHook postInstall
  '';

  meta = {
    description = "Xbox Series to PC compatibility layer, a larp fork, run under Proton";
    homepage = "https://github.com/skuza-oss/vodka";
    license = lib.licenses.gpl3Plus;
    mainProgram = "vodka-run";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
  };
}
