{
  lib,
  python3Packages,
  callPackage,
  copyDesktopItems,
  makeDesktopItem,
}: let
  sources = callPackage ../../_sources/generated.nix {};
in
  python3Packages.buildPythonApplication {
    pname = "registry-spy";
    version = sources.registry-spy.version;
    format = "setuptools";

    src = sources.registry-spy.src;

    nativeBuildInputs = with python3Packages; [setuptools] ++ [copyDesktopItems];

    propagatedBuildInputs = [
      python3Packages.pyside6
      # registry-spy pins python-registry==1.3.1, so keep that label. nixpkgs' new
      # pythonMetadataCheckPhase rejects the package because nixpkgs set its version
      # attr out of sync with the source .dist-info METADATA, so skip that check here.
      (python3Packages.python-registry.overridePythonAttrs (_: {
        version = "1.3.1";
        name = "python-registry-1.3.1";
        dontCheckPythonMetadata = true;
      }))
    ];

    desktopItems = [
      (makeDesktopItem {
        name = "registry-spy";
        exec = "registryspy";
        icon = "registry-spy";
        desktopName = "Registry Spy";
        comment = "Cross-platform Windows Registry browser";
        categories = ["Utility" "System"];
      })
    ];

    # Install Registry Spy's own 512x512 icon (shipped in the source) under hicolor so
    # the desktop entry's Icon=registry-spy resolves to the real app icon.
    postInstall = ''
      install -Dm644 registryspy/img/icon.png \
        $out/share/icons/hicolor/512x512/apps/registry-spy.png
    '';

    doCheck = false;
    # setup.py uses name='registryspy' instead of 'registry-spy'
    dontCheckPythonMetadata = true;

    meta = with lib; {
      description = "Cross-platform Windows Registry browser";
      homepage = "https://github.com/andyjsmith/Registry-Spy";
      license = licenses.gpl3;
      maintainers = [];
      platforms = platforms.all;
    };
  }
