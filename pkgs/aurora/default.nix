{
  lib,
  stdenvNoCC,
  callPackage,
  buildFHSEnv,
  unzip,
  dpkg,
}: let
  sources = callPackage ../../_sources/generated.nix {};
  inherit (sources.aurora) version src;

  auroraBase = stdenvNoCC.mkDerivation {
    pname = "aurora-base";
    inherit version src;

    preferLocalBuild = true;
    requiredSystemFeatures = ["local"];

    nativeBuildInputs = [
      unzip
      dpkg
    ];
    dontConfigure = true;
    dontBuild = true;

    unpackPhase = ''
      runHook preUnpack
      unzip -q $src -d unpacked
      dpkg-deb -x unpacked/*.deb root
      runHook postUnpack
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out/opt $out/share
      cp -a root/opt/aurora $out/opt/aurora
      cp -a root/usr/share/applications $out/share/applications
      cp -a root/usr/share/icons $out/share/icons
      chmod 0644 $out/share/applications/*.desktop

      runHook postInstall
    '';
  };

  auroraFhs = buildFHSEnv {
    name = "aurora";
    runScript = "${auroraBase}/opt/aurora/bin/Aurora";

    targetPkgs = pkgs:
      with pkgs; [
        alsa-lib
        at-spi2-atk
        at-spi2-core
        atk
        cairo
        cups
        dbus
        expat
        fontconfig
        freetype
        gdk-pixbuf
        glib
        gtk3
        libdrm
        libgbm
        libglvnd
        libpulseaudio
        libsecret
        libva
        libx11
        libxcb
        libxcomposite
        libxcursor
        libxdamage
        libxext
        libxfixes
        libxi
        libxinerama
        libxkbcommon
        libxrandr
        libxrender
        libxtst
        libxxf86vm
        mesa
        nspr
        nss
        pango
        pipewire
        stdenv.cc.cc.lib
        systemdLibs
        vulkan-loader
        wayland
        xdg-utils
        zlib
      ];
  };
in
  stdenvNoCC.mkDerivation {
    pname = "aurora";
    inherit version;

    preferLocalBuild = true;
    requiredSystemFeatures = ["local"];

    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;

    installPhase = ''
      runHook preInstall

      mkdir -p $out/bin $out/share
      ln -s ${auroraFhs}/bin/aurora $out/bin/aurora
      ln -s ${auroraBase}/share/applications $out/share/applications
      ln -s ${auroraBase}/share/icons $out/share/icons

      runHook postInstall
    '';

    meta = {
      description = "Music player for local files and home music servers";
      homepage = "https://github.com/nessli420/aurora";
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      license = lib.licenses.asl20;
      platforms = ["x86_64-linux"];
      mainProgram = "aurora";
    };
  }
