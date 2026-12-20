{
  appimageTools,
  fetchurl,
  makeWrapper,
  symlinkJoin,
}:
let
  pname = "eglantine";
  version = "v1.1.0";

  src = fetchurl {
    url = "https://github.com/Eglantine-Community/Eglantine/releases/download/v1.1.0/eglantine_v1.1.0_linux-x86_64-pgo.AppImage";
    hash = "sha256-kGErkudJURcXoDzKVMKIn8SSD6ipFMHVu4xrPMgNF/k=";
  };

  contents = appimageTools.extract { inherit pname version src; };

  fhs = appimageTools.wrapType2 {
    inherit pname version src;
    extraPkgs = pkgs: [
      pkgs.vulkan-loader
      pkgs.libgpg-error
    ];
  };
in
symlinkJoin {
  name = "${pname}-${version}";
  paths = [ fhs ];
  nativeBuildInputs = [ makeWrapper ];

  postBuild = ''
    wrapProgram $out/bin/${pname} \
      --set QT_QPA_PLATFORM xcb \
      --set-default MESA_VK_DEVICE_SELECT 1002:7590 \
      --set-default DRI_PRIME 1

    install -Dm444 ${contents}/usr/share/applications/dev.eglantine.eglantine.desktop \
      $out/share/applications/eglantine.desktop
    install -Dm444 ${contents}/usr/share/icons/hicolor/512x512/apps/dev.eglantine.eglantine.png \
      $out/share/icons/hicolor/512x512/apps/dev.eglantine.eglantine.png
  '';

  meta = {
    description = "Experimental Nintendo Switch 2 emulator derived from Eden, Yuzu and Sudachi (upstream AppImage)";
    homepage = "https://github.com/Djihads80/Eglantine";
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
