{
  pkgs,
  callPackage,
  ...
}: let
  sources = callPackage ../../_sources/generated.nix {};
  inherit
    (pkgs)
    lib
    buildGoModule
    pkg-config
    makeWrapper
    ffmpeg
    yt-dlp
    nodejs
    ;
  version = lib.removePrefix "v" sources.echo-music.version;

  # The GUI is purego/dlopen (ldd shows only glibc): it loads its GTK and
  # WebKitGTK stack by bare soname at runtime, so these have to sit on
  # LD_LIBRARY_PATH rather than only in buildInputs.
  runtimeLibs = with pkgs; [
    glib
    gtk3
    gdk-pixbuf
    pango
    cairo
    harfbuzz
    libepoxy
    webkitgtk_4_1
    libsoup_3
    libayatana-appindicator
    alsa-lib
    gtk-layer-shell
    librsvg
  ];
in
  buildGoModule {
    pname = "echo-music";
    inherit version;
    inherit (sources.echo-music) src;

    vendorHash = "sha256-mHfgsRBMDux6mV/10NWN4OTr9esLLzZXcdVJutDbEUo=";

    nativeBuildInputs = [pkg-config makeWrapper];

    subPackages = ["."];

    ldflags = ["-s" "-w" "-X" "main.version=${version}"];

    # Upstream's mygo wrapper bundles yt-dlp/ffmpeg into the app tree; the AUR
    # package shows a plain build is enough and finds those tools on PATH, where
    # yt-dlp also wants a JS runtime, hence nodejs.
    postInstall = ''
      mainbin=$(find "$out/bin" -maxdepth 1 -type f | head -n1)
      mv "$mainbin" "$out/bin/.echo-music-unwrapped"
      makeWrapper "$out/bin/.echo-music-unwrapped" "$out/bin/echo-music" \
        --prefix PATH : ${lib.makeBinPath [ffmpeg yt-dlp nodejs]} \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs}
    '';

    meta = {
      description = "Lightweight desktop music player for YouTube Music";
      homepage = "https://github.com/EchoMusicApp/Desktop";
      license = lib.licenses.gpl3Only;
      platforms = ["x86_64-linux"];
      mainProgram = "echo-music";
    };
  }
