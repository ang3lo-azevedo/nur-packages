{
  lib,
  stdenv,
  callPackage,
  fetchFromGitHub,
  cmake,
  ninja,
  pkg-config,
  python3,
  gobject-introspection,
  go,
  glib,
  wrapGAppsHook4,
  desktop-file-utils,
  gtk4,
  libadwaita,
  libsecret,
  fontconfig,
  pango,
  libsoup_3,
  webkitgtk_6_0,
  glib-networking,
  sqlite,
  zlib,
  libuv,
  libzip,
  curl,
  openssl,
  gst_all_1,
}: let
  sources = callPackage ../../_sources/generated.nix {};

  # Not in nixpkgs. Upstream builds it from a submodule with only JSON enabled.
  reflect-cpp = stdenv.mkDerivation rec {
    pname = "reflect-cpp";
    version = "0.27.1";

    src = fetchFromGitHub {
      owner = "getml";
      repo = "reflect-cpp";
      rev = "v${version}";
      hash = "sha256-+2EUMQQVfw3k/bkrGJqw9zBlKJ9aXP4ZN4wPZmhDBFc=";
    };

    nativeBuildInputs = [cmake ninja];

    cmakeFlags = [
      (lib.cmakeBool "REFLECTCPP_INSTALL" true)
      (lib.cmakeBool "REFLECTCPP_JSON" true)
      (lib.cmakeBool "REFLECTCPP_USE_VCPKG" false)
      (lib.cmakeBool "REFLECTCPP_BUILD_SHARED" false)
      (lib.cmakeBool "CMAKE_POSITION_INDEPENDENT_CODE" true)
      (lib.cmakeFeature "CMAKE_CXX_STANDARD" "20")
    ];
  };
in
  stdenv.mkDerivation {
    pname = "orion-browser-linux";
    version = "0.4.3-unstable-${sources.orion-browser-linux.date}";

    inherit (sources.orion-browser-linux) src;

    patches = [
      # Link against nixpkgs webkitgtk_6_0 instead of building the WebKit
      # submodule, and resolve sqlite/libuv via pkg-config.
      ./system-deps.patch
    ];

    nativeBuildInputs = [
      cmake
      ninja
      pkg-config
      # The bundled blueprint-compiler needs GTK/Adw typelibs through PyGObject.
      (python3.withPackages (ps: [ps.pygobject3]))
      gobject-introspection
      go
      glib
      wrapGAppsHook4
      desktop-file-utils
    ];

    buildInputs =
      [
        gtk4
        libadwaita
        libsecret
        fontconfig
        pango
        libsoup_3
        webkitgtk_6_0
        glib-networking
        sqlite
        zlib
        libuv
        libzip
        reflect-cpp
        curl
        openssl
      ]
      ++ (with gst_all_1; [
        gstreamer
        gst-plugins-base
        gst-plugins-good
        gst-plugins-bad
        gst-libav
      ]);

    cmakeFlags = [
      (lib.cmakeBool "ENABLE_WEBKIT" true)
      (lib.cmakeBool "ORION_USE_SYSTEM_DEPS" true)
      (lib.cmakeBool "ORION_COMMON_USE_GLIB" true)
      (lib.cmakeFeature "GO_EXECUTABLE" (lib.getExe go))
    ];

    # The IDL code generators run through `go run` during the build.
    preConfigure = ''
      export GOCACHE=$TMPDIR/go-cache
      export GOPATH=$TMPDIR/go
      export GOTOOLCHAIN=local
    '';

    postInstall = ''
      rm -f $out/bin/app.gdbserver.sh
      rm -rf $out/include $out/lib/cmake

      # Matches the GApplication id of non-Flatpak builds, so the compositor
      # can map the window to this desktop entry and icon.
      app_id=com.kagi.Orion.native
      for size in 16 32 64 128 256; do
        install -Dm644 ../cmake/app_icon_$size.png \
          $out/share/icons/hicolor/''${size}x$size/apps/$app_id.png
      done

      install -Dm644 ../cmake/app.desktop.in $out/share/applications/$app_id.desktop
      substituteInPlace $out/share/applications/$app_id.desktop \
        --replace-fail '${"$"}{APPLICATION_SUMMARY}' 'Orion Web Browser by Kagi' \
        --replace-fail '${"$"}{APPLICATION_COMMAND}' 'oriongtk' \
        --replace-fail '${"$"}{APPLICATION_ID}' "$app_id" \
        --replace-fail '${"$"}{APPLICATION_NAME}' 'Orion Beta'
      desktop-file-validate $out/share/applications/$app_id.desktop
    '';

    meta = {
      description = "Orion web browser for Linux by Kagi (WebKitGTK, GTK4/libadwaita)";
      homepage = "https://github.com/kagisearch/orion-linux";
      license = lib.licenses.asl20;
      platforms = lib.platforms.linux;
      mainProgram = "oriongtk";
    };
  }
