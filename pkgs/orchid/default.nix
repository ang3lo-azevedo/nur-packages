{
  appimageTools,
  callPackage,
  makeWrapper,
  symlinkJoin,
}:
let
  sources = callPackage ../../_sources/generated.nix { };
  pname = "orchid";
  version = sources.orchid.version;
  src = sources.orchid.src;

  contents = appimageTools.extract { inherit pname version src; };

  fhs = appimageTools.wrapType2 {
    inherit pname version src;
    extraPkgs = pkgs: [
      pkgs.vulkan-loader
      pkgs.libgpg-error
      pkgs.xcb-util-cursor
    ];
  };
in
symlinkJoin {
  name = "${pname}-${version}";
  paths = [ fhs ];
  nativeBuildInputs = [ makeWrapper ];

  postBuild = ''
    # Prefer eGPU by default and use xcb (bundled Qt lacks wayland plugin)
    wrapProgram $out/bin/${pname} \
      --set QT_QPA_PLATFORM xcb \
      --set-default MESA_VK_DEVICE_SELECT 1002:7590 \
      --set-default DRI_PRIME 1

    install -Dm444 ${contents}/usr/share/applications/dev.eden_emu.eden.desktop \
      $out/share/applications/${pname}.desktop
    install -Dm444 ${contents}/usr/share/icons/hicolor/512x512/apps/dev.orchid.orchid.png \
      $out/share/icons/hicolor/512x512/apps/dev.orchid.orchid.png
  '';

  meta = {
    description = "Very experimental Nintendo Switch 2 emulator derived from Eden, Yuzu and Sudachi (upstream AppImage)";
    homepage = "https://github.com/MythosOfs/Orchid";
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
