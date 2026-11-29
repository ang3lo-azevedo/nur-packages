{
  appimageTools,
  fetchurl,
  makeWrapper,
  symlinkJoin,
}:
let
  pname = "cheezyemu";
  version = "build-12";

  src = fetchurl {
    url = "https://github.com/CheezerWheezer/CheezyEmu/releases/download/${version}/cheezyemu-linux-x86_64-pgo.AppImage";
    hash = "sha256-vIO18amxrPDhtWEGvYMgqtn8DcTveJqojcuLhETf+c4=";
  };

  contents = appimageTools.extract { inherit pname version src; };

  fhs = appimageTools.wrapType2 {
    inherit pname version src;
    extraPkgs = pkgs: [
      pkgs.vulkan-loader
      pkgs.libgpg-error
      pkgs.libusb1
    ];
  };
in
symlinkJoin {
  name = "${pname}-${version}";
  paths = [ fhs ];
  nativeBuildInputs = [ makeWrapper ];

  postBuild = ''
    wrapProgram $out/bin/${pname} \
      --prefix LD_LIBRARY_PATH : /lib64:/usr/lib64 \
      --set-default MESA_VK_DEVICE_SELECT 1002:7590 \
      --set-default DRI_PRIME 1

    install -Dm444 ${contents}/io.github.cheezerwheezer.cheezyemu.desktop \
      $out/share/applications/io.github.cheezerwheezer.cheezyemu.desktop

    install -Dm444 ${contents}/usr/share/icons/hicolor/256x256/apps/io.github.cheezerwheezer.cheezyemu.png \
      $out/share/icons/hicolor/256x256/apps/io.github.cheezerwheezer.cheezyemu.png
  '';

  meta = {
    description = "CheezyEmu: AMD-tuned Nintendo Switch and Switch 2 emulator (upstream AppImage)";
    homepage = "https://github.com/CheezerWheezer/CheezyEmu";
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
