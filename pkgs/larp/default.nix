{
  lib,
  stdenvNoCC,
  callPackage,
  fetchurl,
  runtimeShell,
  pkgsCross,
  directx-shader-compiler,
  # nvfetcher entry: larp (the pin) or larp-main
  source ? "larp",
}:
let
  src' = (callPackage ../../_sources/generated.nix { }).${source};
  pname = source;
  # a commit pin has no tag to take the version from
  version =
    if lib.hasPrefix "v" src'.version then
      lib.removePrefix "v" src'.version
    else
      "unstable-${builtins.substring 0 7 src'.version}";

  mingw = pkgsCross.mingw-msvcrt-x86_64;

  # upstream targets MSVC, but its build.rs only adds MSVC linker flags
  # (Agility SDK exports, delay loads) that Proton doesn't need
  larpExe = mingw.rustPlatform.buildRustPackage {
    pname = "${pname}-exe";
    inherit version;
    inherit (src') src;

    cargoLock = src'.cargoLock."Cargo.lock";

    cargoBuildFlags = [
      "-p"
      "larp"
    ];

    # shader-replace
    nativeBuildInputs = [ directx-shader-compiler ];
    DXC = "dxc";

    buildInputs = [
      mingw.windows.pthreads
      mingw.windows.mcfgthreads
    ];
    # D3D12MemAlloc (C++): libstdc++ here uses mcfgthread, IID_* are in libuuid
    RUSTFLAGS = lib.concatStringsSep " " [
      # as upstream's linux/build.sh
      "-C target-cpu=x86-64-v3"
      "-L ${mingw.windows.pthreads}/lib"
      "-L ${mingw.windows.mcfgthreads}/lib"
      "-C link-arg=-lmcfgthread"
      "-C link-arg=-luuid"
    ];

    postInstall = ''
      cp -r target/shader-replace $out/shader-replace
    '';

    doCheck = false;
  };

  # FSR 4 DLLs, same hashes as linux/setup.sh
  fsrDll =
    name: hash:
    fetchurl {
      url = "https://raw.githubusercontent.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/v2.4.0/Kits/FidelityFX/signedbin/amd_fidelityfx_${name}_dx12.dll";
      inherit hash;
    };
in
stdenvNoCC.mkDerivation {
  inherit pname version;
  inherit (src') src;

  dontBuild = true;

  # release zip layout, linux/run.sh looks in bin/
  installPhase = ''
    runHook preInstall

    share=$out/share/larp
    mkdir -p $share/bin/fsr
    cp -r linux .larp-root $share/
    cp ${larpExe}/bin/larp.exe $share/bin/
    # MinGW runtime larp.exe links to, loaded from beside it
    cp ${mingw.stdenv.cc.cc.lib}/x86_64-w64-mingw32/lib/{libstdc++-6,libgcc_s_seh-1}.dll $share/bin/
    cp ${mingw.windows.mcfgthreads}/bin/libmcfgthread-2.dll $share/bin/
    cp -r ${larpExe}/shader-replace $share/bin/shader-replace
    cp ${fsrDll "loader" "sha256-4hkdPAgovkXriv/U4+wDePIpOtw0W3cqcXDtzzsCHss="} $share/bin/fsr/amd_fidelityfx_loader_dx12.dll
    cp ${fsrDll "upscaler" "sha256-qtT8zMspCEplX5pPn2E70iyMA/tKD4hAFIzGVDtMys4="} $share/bin/fsr/amd_fidelityfx_upscaler_dx12.dll
    cp ${fsrDll "framegeneration" "sha256-5oQyUvWLA0Gg2A9qILwNhAZD7pW8SMIsrAh0U0RXe7Y="} $share/bin/fsr/amd_fidelityfx_framegeneration_dx12.dll

    # not symlinks: the scripts source common.sh from the directory they're called from
    mkdir -p $out/bin
    for s in run setup; do
      printf '#!${runtimeShell}\nexec %s "$@"\n' "$share/linux/$s.sh" > $out/bin/larp-$s
      chmod +x $out/bin/larp-$s
    done

    runHook postInstall
  '';

  meta = {
    description = "Xbox Series to PC compatibility layer, run under Proton";
    homepage = "https://git.larpcity.xyz/larpcity/larp";
    license = lib.licenses.gpl3Plus;
    mainProgram = "larp-run";
    platforms = [ "x86_64-linux" ];
  };
}
