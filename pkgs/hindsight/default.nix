{
  lib,
  python3Packages,
  callPackage,
}: let
  sources = callPackage ../../_sources/generated.nix {};
in
  python3Packages.buildPythonApplication {
    pname = "hindsight";
    version = lib.removePrefix "v" sources.hindsight.version;
    pyproject = true;

    src = sources.hindsight.src;

    build-system = with python3Packages; [setuptools];

    dependencies = with python3Packages; [
      bottle
      brotli
      keyring
      protobuf
      puremagic
      pycryptodomex
      rich
      tzdata
      xlsxwriter
      zstd
    ];

    pythonRelaxDeps = ["puremagic" "zstd"];

    # setup.py uses name='pyhindsight' and a derived YYYYMMDD version, not hindsight/2026.06
    dontCheckPythonMetadata = true;

    pythonImportsCheck = ["pyhindsight"];

    # The entry points import the "hindsight" module, but bin/ comes first on the
    # path and hindsight.py there is a shell wrapper.
    postFixup = ''
      ln -sf hindsight.py $out/bin/hindsight
      ln -sf hindsight_gui.py $out/bin/hindsight-gui
    '';

    meta = with lib; {
      description = "Browser forensics for Google Chrome and Chromium";
      homepage = "https://github.com/obsidianforensics/hindsight";
      license = licenses.asl20;
      maintainers = [];
      mainProgram = "hindsight.py";
    };
  }
