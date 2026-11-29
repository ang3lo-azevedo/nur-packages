{
  stdenvNoCC,
  callPackage,
  makeWrapper,
  cacert,
}:
let
  sources = callPackage ../../_sources/generated.nix { };
in
stdenvNoCC.mkDerivation {
  pname = "lichii-shader-sync";
  inherit (sources.lichii-shader-sync) version src;

  dontUnpack = true;
  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/lichii-sync
    wrapProgram $out/bin/lichii-sync \
      --set-default SSL_CERT_FILE ${cacert}/etc/ssl/certs/ca-bundle.crt
    runHook postInstall
  '';

  meta = {
    description = "Downloads shared Vulkan shader caches into Lichii/Eden to reduce first-play stutter";
    homepage = "https://github.com/oceanpacificpeace/lichii-shader-sync";
    mainProgram = "lichii-sync";
    platforms = [ "x86_64-linux" ];
  };
}
