{
  lib,
  python3Packages,
  fetchurl,
}:
python3Packages.buildPythonPackage rec {
  pname = "heicreader";
  # The version every LEAPP tool pins
  version = "0.1.0";
  format = "wheel";

  # The wheel holds a static Go decoder, and PyPI has no release
  src = fetchurl {
    url = "https://github.com/abrignoni/heicreader/releases/download/v${version}/heicreader-${version}-py3-none-manylinux_2_17_x86_64.manylinux2014_x86_64.musllinux_1_1_x86_64.whl";
    hash = "sha256-Wvwf5eFIdxRj9KQC944Mnz/L6TcXE0LDDvlepxFVTmU=";
  };

  pythonImportsCheck = ["heicreader"];

  meta = {
    description = "Read HEIC and HEIF images with a bundled Go decoder";
    homepage = "https://github.com/abrignoni/heicreader";
    license = lib.licenses.mit;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    platforms = ["x86_64-linux"];
  };
}
