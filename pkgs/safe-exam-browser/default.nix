{
  lib,
  stdenv,
  callPackage,
  qt6,
  zlib,
  openssl,
  pkg-config,
  copyDesktopItems,
  makeDesktopItem,
  allowMultipleDisplays ? true,
  standardConfigKey ? false,
}:
let
  sources = callPackage ../../_sources/generated.nix { };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "safe-exam-browser";
  inherit (sources.safe-exam-browser) version src;

  nativeBuildInputs = [
    qt6.qmake
    qt6.wrapQtAppsHook
    pkg-config
    copyDesktopItems
  ];

  buildInputs = [
    qt6.qtbase
    qt6.qtwebengine
    qt6.qtdeclarative
    qt6.qtsvg
    zlib
    openssl
  ];

  patches = [
    ./run-in-session.patch
  ]
  ++ lib.optional allowMultipleDisplays ./allow-multiple-displays.patch
  ++ lib.optional standardConfigKey ./standard-config-key.patch;

  qmakeFlags = [
    "CONFIG+=force_qtwebengine"
    "DEFINES+=SEB_DEV_BYPASS_OPTION=1"
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 bin/safe-exam-browser $out/bin/safe-exam-browser
    install -Dm644 assets/icons/safe-exam-browser.png \
      $out/share/icons/hicolor/256x264/apps/safe-exam-browser.png

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "safe-exam-browser";
      desktopName = "Safe Exam Browser";
      comment = "Launch secure exams, open .seb files, and handle seb:// links";
      exec = "safe-exam-browser %u";
      icon = "safe-exam-browser";
      terminal = false;
      categories = [
        "Education"
        "Network"
      ];
      mimeTypes = [
        "application/x-seb"
        "x-scheme-handler/seb"
        "x-scheme-handler/sebs"
      ];
      startupWMClass = "Safe Exam Browser";
    })
  ];

  meta = with lib; {
    description = "Community-driven Linux edition of Safe Exam Browser (Qt WebEngine)";
    homepage = "https://github.com/Jvr2022/seb-linux";
    license = licenses.mpl20;
    mainProgram = "safe-exam-browser";
    platforms = platforms.linux;
  };
})
