{
  lib,
  appimageTools,
  makeDesktopItem,
  callPackage,
  clang,
  lld,
  gcc,
  sdl3,
  libopus,
  libvpx,
  dav1d,
  zstd,
  vulkan-loader,
}: let
  sources = callPackage ../../_sources/generated.nix {};
  inherit (sources.nx2navi) version src;
  pname = "nx2navi";

  headerPkgs = [sdl3 libopus libvpx dav1d zstd];
  libPkgs = headerPkgs ++ [vulkan-loader gcc.cc.lib];

  extracted = appimageTools.extract {inherit pname version src;};

  desktopItem = makeDesktopItem {\
    name = "nx2navi";
    exec = "nx2navi";
    icon = "nx2navi";
    desktopName = "NX2navi";
    comment = "Build and play Ocarina of Time (Switch 2) from your own dump";
    categories = ["Game"];
  };
in
  appimageTools.wrapType2 {
    inherit pname version src;

    extraPkgs = _:
      [
        clang
        lld
        gcc
      ]
      ++ map lib.getDev headerPkgs
      ++ map lib.getLib libPkgs;

    profile = ''
      export CPATH=${lib.makeSearchPathOutput "dev" "include" headerPkgs}
      export LIBRARY_PATH=${lib.makeLibraryPath libPkgs}
    '';

    extraInstallCommands = ''
      install -Dm644 ${extracted}/nx2navi.png \
        $out/share/icons/hicolor/256x256/apps/nx2navi.png
      mkdir -p $out/share/applications
      cp ${desktopItem}/share/applications/* $out/share/applications/
    '';

    meta = with lib; {
      description = "Static recompilation of The Legend of Zelda: Ocarina of Time for Switch 2 (Linux build kit)";
      longDescription = ''
        NX2navi recompiles Ocarina of Time (Switch 2, game 1.1.1) into a native Vulkan
        executable from the player's own legally dumped game files.
      '';
      homepage = "https://github.com/tangerineturtle1/NX2navi";
      license = licenses.unfree;
      maintainers = [];
      mainProgram = "nx2navi";
      platforms = ["x86_64-linux"];
    };
  }
