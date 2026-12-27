{
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  cacert,
}:
stdenvNoCC.mkDerivation rec {
  pname = "lichii-shader-sync";
  version = "1.2.1";

  # Upstream removed its releases: pinned here because nvfetcher aborts on a 404.
  src = fetchurl {
    url = "https://github.com/oceanpacificpeace/lichii-shader-sync/releases/download/v${version}/lichii-sync-linux-amd64";
    hash = "sha256-n1qXKKPoDTOXCHR3oWmoDZbSv8OY7qK5LLEdO49Spps=";
  };

  # Keeps it out of CI, which cannot download the source.
  preferLocalBuild = true;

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
