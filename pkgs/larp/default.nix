{
  lib,
  stdenvNoCC,
  callPackage,
  runtimeShell,
  unzip,
}:
let
  src' = (callPackage ../../_sources/generated.nix { }).larp;
  version = lib.removePrefix "v" src'.version;
in
stdenvNoCC.mkDerivation {
  pname = "larp";
  inherit version;
  inherit (src') src;

  nativeBuildInputs = [ unzip ];

  # the release zip holds one ready-to-run Larp/ folder
  sourceRoot = "Larp";

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    larp=$out/share/larp/Larp
    mkdir -p "$larp"
    cp -r . "$larp"
    find "$larp/linux" -name '*.sh' -exec chmod +x {} +

    # run.sh and setup.sh take the runtime root to be their own parent and write
    # under LARP_HOME, which linux.env points outside the store. The wrappers
    # only forward, so the game folder stays read-only in the store.
    mkdir -p $out/bin
    for s in run setup; do
      printf '#!${runtimeShell}\nexec %s "$@"\n' "$larp/linux/$s.sh" > $out/bin/larp-$s
      chmod +x $out/bin/larp-$s
    done

    runHook postInstall
  '';

  meta = {
    description = "Xbox Series to PC compatibility layer, run under Proton";
    homepage = "https://git.larpcity.xyz/larpcity/larp";
    license = lib.licenses.gpl3Plus;
    mainProgram = "larp-run";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
  };
}
