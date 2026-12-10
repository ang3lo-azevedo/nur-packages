{
  appimageTools,
  brotli,
  fetchurl,
  gnutar,
  runCommand,
}: let
  pname = "discord-phoenix";
  version = "2.0.100825";

  src = fetchurl {
    url = "https://development.dl2.discordapp.net/distro/phoenix/development/linux/x64/2.0.100825/full.distro";
    hash = "sha256-DXwvix5nLvluDtKT46Urf/IEvJfuE2pXh/3+V73aVAI=";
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

      cp $out/usr/share/applications/com.discord.libdiscord.desktop $out/com.discord.libdiscord.desktop
      chmod u+w $out/com.discord.libdiscord.desktop
      echo "X-AppImage-Version=${version}" >> $out/com.discord.libdiscord.desktop
    '';
in
  appimageTools.wrapAppImage {
    inherit pname version contents;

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
      description = "Discord Phoenix (native libdiscord/GPUI desktop client)";
      homepage = "https://discord.com";
      mainProgram = pname;
      platforms = ["x86_64-linux"];
    };
  }
