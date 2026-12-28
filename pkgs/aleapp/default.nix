{
  lib,
  stdenvNoCC,
  python3,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  callPackage,
  bencoding,
  mister-skinnylegs,
  pyliblzfse,
}: let
  sources = callPackage ../../_sources/generated.nix {};
  writable-copies = callPackage ../leapp-common {};

  py = python3.override {
    packageOverrides = _: prev: {
      geopandas = prev.geopandas.overridePythonAttrs (_: {
        doCheck = false;
      });
    };
  };

  # blackboxprotobuf is left out on purpose: upstream runs its own vendored copy
  python = py.withPackages (
    ps:
      with ps; [
        writable-copies
        argon2-cffi
        bcrypt
        beautifulsoup4
        bencoding
        brotli
        cryptography
        dulwich
        fitdecode
        folium
        inflate64
        msgpack
        packaging
        pillow
        polyline
        protobuf
        sqlcipher3
        pycryptodome
        pyliblzfse
        pytz
        mister-skinnylegs
        simplekml
        xlsxwriter
        xmltodict
        tkinter
        zstandard
        (callPackage ../heicreader {})
      ]
  );
in
  stdenvNoCC.mkDerivation {
    pname = "aleapp";
    version = lib.removePrefix "v" sources.aleapp.version;

    src = sources.aleapp.src;

    nativeBuildInputs = [
      makeWrapper
      copyDesktopItems
    ];

    dontBuild = true;

    desktopItems = [
      (makeDesktopItem {
        name = "aleapp";
        desktopName = "ALEAPP";
        comment = "Parse Android extractions into a forensic report";
        exec = "aleapp-gui";
        icon = "aleapp";
        categories = [
          "System"
          "Utility"
        ];
      })
    ];

    # It has no installer and finds its artifact plugins and report assets
    # relative to its own scripts, so the tree is kept whole.
    installPhase = ''
      runHook preInstall
      mkdir -p $out/share/aleapp $out/bin
      install -Dm444 assets/icon.png $out/share/icons/hicolor/256x256/apps/aleapp.png
      cp -r aleapp.py aleappGUI.py assets data leapp_functions scripts $out/share/aleapp/
      makeWrapper ${python}/bin/python $out/bin/aleapp --add-flags $out/share/aleapp/aleapp.py
      makeWrapper ${python}/bin/python $out/bin/aleapp-gui --add-flags $out/share/aleapp/aleappGUI.py
      runHook postInstall
    '';

    meta = with lib; {
      description = "Android Logs Events And Protobuf Parser";
      homepage = "https://github.com/abrignoni/ALEAPP";
      license = licenses.mit;
      maintainers = [];
      mainProgram = "aleapp";
      platforms = platforms.linux;
    };
  }
