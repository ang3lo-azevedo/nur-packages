{
  appimageTools,
  fetchurl,
  makeWrapper,
  symlinkJoin,
}:
let
  pname = "hookshot";
  version = "2.1.0";
  # Upstream repository deleted: pinned here because nvfetcher aborts on a 404.
  src = fetchurl {
    url = "https://github.com/NotRexed/Hookshot/releases/download/v${version}/Hookshot-v${version}-x86_64.AppImage";
    hash = "sha256-wLLpWK4A3FYAchVPiQub5CJySr2btSLWr9mSJ4i4bgI=";
  };

  contents = appimageTools.extract { inherit pname version src; };

  fhs = appimageTools.wrapType2 {
    inherit pname version src;
    extraPkgs = pkgs: [
      pkgs.stdenv.cc.cc.lib
      pkgs.zlib
      pkgs.vulkan-loader
      pkgs.libGL
      pkgs.libx11
      pkgs.libxext
      pkgs.libxrender
      pkgs.libxkbcommon
      pkgs.fontconfig
      pkgs.freetype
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

    install -Dm444 ${contents}/hookshot-builder.desktop \
      $out/share/applications/hookshot.desktop
    substituteInPlace $out/share/applications/hookshot.desktop \
      --replace-warn "Exec=AppRun" "Exec=${pname}"

    install -Dm444 ${contents}/usr/share/icons/hicolor/256x256/apps/hookshot.png \
      $out/share/icons/hicolor/256x256/apps/hookshot.png
  '';

  meta = {
    description = "Hookshot: static recompilation of Ocarina of Time (Switch 2 remake) that runs natively (upstream AppImage builder)";
    homepage = "https://github.com/NotRexed/Hookshot";
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
