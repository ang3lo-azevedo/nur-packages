{
  appimageTools,
  fetchurl,
  makeWrapper,
  symlinkJoin,
}:
let
  pname = "smiley-eglantine";
  version = "branch-smileytatsu-dev-experimental-merge-74dc0c7d";

  src = fetchurl {
    url = "https://github.com/SmileyTatsu/Eglantine/releases/download/${version}/eglantine-linux-x86_64-pgo.AppImage";
    hash = "sha256-2XLMq1FFqNes0dk9AVIJ51qixzdapj4ff9kHJZuCkW4=";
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

    install -Dm444 ${contents}/usr/share/applications/dev.eglantine.eglantine.desktop \
      $out/share/applications/${pname}.desktop
    substituteInPlace $out/share/applications/${pname}.desktop \
      --replace-warn "Name=Eglantine" "Name=Eglantine (SmileyTatsu)" \
      --replace-warn "Exec=eglantine" "Exec=${pname}" \
      --replace-warn "Icon=dev.eglantine.eglantine" "Icon=${pname}" \
      --replace-warn "StartupWMClass=eglantine" "StartupWMClass=${pname}"

    install -Dm444 ${contents}/usr/share/icons/hicolor/512x512/apps/dev.eglantine.eglantine.png \
      $out/share/icons/hicolor/512x512/apps/${pname}.png
  '';

  meta = {
    description = "Experimental Nintendo Switch 2 emulator (SmileyTatsu's Eglantine fork, derived from Eden, Yuzu and Sudachi; upstream AppImage)";
    homepage = "https://github.com/SmileyTatsu/Eglantine";
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
