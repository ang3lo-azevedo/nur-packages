{
  appimageTools,
  brotli,
  fetchurl,
  gnutar,
  makeDesktopItem,
  runCommand,
}: let
  pname = "discord-phoenix";
  version = "2.0.101652";

  src = fetchurl {
    url = "https://stable.dl2.discordapp.net/distro/phoenix/stable/linux/x64/2.0.101652/full.distro";
    hash = "sha256-UXd5pUiBUTFOCiiwI3ZQm+iWwF7L/iNf0GJpO/kaZN0=";
  };

  contents =
    runCommand "${pname}-${version}-extracted"
    {
      nativeBuildInputs = [
        brotli
        gnutar
      ];
      preferLocalBuild = true;
      strictDeps = true;
    }
    ''
      mkdir -p $out/usr
      brotli -dc ${src} | tar --no-same-owner -xf - -C $out/usr --strip-components=1 files

      cat > $out/AppRun <<'EOF'
      #!/bin/sh
      here="$(dirname "$(readlink -f "$0")")"
      exec "$here/usr/bin/discord-phoenix" "$@"
      EOF
      chmod +x $out/AppRun
    '';

  desktopItem = makeDesktopItem {
    name = "com.discord.libdiscord";
    desktopName = "Discord Phoenix";
    genericName = "Internet Messenger";
    comment = "All-in-one voice and text chat for gamers that's free, secure, and works on both your desktop and phone.";
    exec = "discord-phoenix %u";
    icon = "discord";
    startupWMClass = "com.discord.libdiscord";
    categories = [
      "Network"
      "InstantMessaging"
    ];
    startupNotify = true;
  };
in
  appimageTools.wrapAppImage {
    inherit pname version;
    # nixos-26.05 only accepts src here, newer versions accept both.
    src = contents;

    extraPkgs = pkgs: [
      pkgs.vulkan-loader
      pkgs.libglvnd
      pkgs.libva
      pkgs.at-spi2-atk
      pkgs.at-spi2-core
      pkgs.libxkbcommon
    ];

    extraInstallCommands = ''
      if [ -f ${contents}/usr/share/applications/com.discord.libdiscord.desktop ]; then
        install -Dm444 ${contents}/usr/share/applications/com.discord.libdiscord.desktop \
          $out/share/applications/com.discord.libdiscord.desktop
      else
        install -Dm444 ${desktopItem}/share/applications/com.discord.libdiscord.desktop \
          $out/share/applications/com.discord.libdiscord.desktop
      fi
      if [ -d ${contents}/usr/share/icons ]; then
        cp -r ${contents}/usr/share/icons $out/share/
      fi
    '';

    meta = {
      description = "Discord Phoenix (native libdiscord/GPUI desktop client)";
      homepage = "https://discord.com";
      mainProgram = pname;
      platforms = ["x86_64-linux"];
    };
  }
