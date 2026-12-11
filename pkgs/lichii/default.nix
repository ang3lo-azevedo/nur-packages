{
  appimageTools,
  fetchurl,
  makeWrapper,
  symlinkJoin,
}:
let
  pname = "lichii";
  version = "build-650";

  src = fetchurl {
    url = "https://github.com/zortos293/Lichii/releases/download/${version}/lichii-linux-x86_64-pgo.AppImage";
    hash = "sha256-7ehyaGh8nWz1T861PJlqC6vDEkVr+TTty/u/yhoWKKk=";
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
    # Prefer eGPU by default and use xcb (bundled Qt lacks wayland plugin)
    wrapProgram $out/bin/${pname} \
      --set QT_QPA_PLATFORM xcb \
      --set-default MESA_VK_DEVICE_SELECT 1002:7590 \
      --set-default DRI_PRIME 1

    install -Dm444 ${contents}/usr/share/applications/io.github.zortos293.lichii.desktop \
      $out/share/applications/lichii.desktop
    install -Dm444 ${contents}/usr/share/icons/hicolor/256x256/apps/io.github.zortos293.lichii.png \
      $out/share/icons/hicolor/256x256/apps/io.github.zortos293.lichii.png
  '';

  meta = {
    description = "Experimental Nintendo Switch 2 emulator (zortos293's Eglantine fork, branded Lichii; upstream AppImage)";
    homepage = "https://github.com/zortos293/Lichii";
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
