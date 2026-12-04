{
  appimageTools,
  fetchurl,
}:
let
  pname = "discord-phoenix";
  version = "gef01fa9";

  src = fetchurl {
    url = "https://dl.redeem.saarland/desktop/gef01fa9/linux-x64.AppImage";
    hash = "sha256-fnaAoyiDIgMgkk+hsIZiS0HeIwP44hjSH4ZyP8kW01k=";
  };

  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraPkgs = pkgs: [
    pkgs.vulkan-loader
    pkgs.libglvnd
    pkgs.libva
    pkgs.at-spi2-atk
    pkgs.at-spi2-core
    pkgs.libxkbcommon
  ];

  extraInstallCommands = ''
    install -Dm444 ${contents}/usr/share/applications/com.discord.libdiscord.desktop \
      $out/share/applications/com.discord.libdiscord.desktop
    cp -r ${contents}/usr/share/icons $out/share/
  '';

  meta = {
    description = "Discord Phoenix (native libdiscord/GPUI desktop client leak, AppImage)";
    homepage = "https://discord.com";
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
  };
}
