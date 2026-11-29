{
  appimageTools,
  fetchurl,
  makeWrapper,
  symlinkJoin,
}:
let
  pname = "pokedinner";
  version = "2.5.0";

  src = fetchurl {
    url = "https://git.eden-emu.dev/Franseven/PokeDinner-a-Eglantine-Fork/releases/download/${version}/Eglantine-PokeDinner-${version}-linux-x86_64.AppImage";
    hash = "sha256-l91FM6IAajoFi2mzxfEOptwZ9CYZKfFp3DPA6CLAIbg=";
  };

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

    install -Dm444 ${contents}/eglantine.desktop \
      $out/share/applications/${pname}.desktop
    substituteInPlace $out/share/applications/${pname}.desktop \
      --replace-warn "Name=Eglantine" "Name=PokeDinner (Eglantine fork)" \
      --replace-warn "Exec=eglantine" "Exec=${pname}" \
      --replace-warn "Icon=eglantine" "Icon=${pname}" \
      --replace-warn "StartupWMClass=eglantine" "StartupWMClass=${pname}"

    install -Dm444 ${contents}/eglantine.png \
      $out/share/icons/hicolor/512x512/apps/${pname}.png
  '';

  meta = {
    description = "PokeDinner: a fork of the Eglantine Switch emulator (upstream AppImage)";
    homepage = "https://git.eden-emu.dev/Franseven/PokeDinner-a-Eglantine-Fork";
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
