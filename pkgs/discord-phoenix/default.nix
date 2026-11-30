{
  appimageTools,
  fetchurl,
}:
let
  pname = "discord-phoenix";
  version = "gbd95647";

  src = fetchurl {
    url = "https://dl.redeem.saarland/desktop/gbd95647/linux-x64.AppImage";
    hash = "sha256-jEy1dz406NXFEW2OghzMUebBl4Y2cE8hQ2AGNhQrBZw=";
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
