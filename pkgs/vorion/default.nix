{
  lib,
  stdenv,
  fetchFromGitHub,
  rustPlatform,
  cargo-tauri,
  nodejs,
  pkg-config,
  wrapGAppsHook4,
  pnpm_10,
  pnpmConfigHook,
  fetchPnpmDeps,
  openssl,
  webkitgtk_4_1,
  desktop-file-utils,
  yq-go,
  fetchurl,
  cmake,
  ninja,
  gst_all_1,
  libnice,
  glib-networking,
  libsysprof-capture,
  libayatana-appindicator,
  pipewire,
}:
let
  shelterJs = fetchurl {
    url = "https://raw.githubusercontent.com/uwu/shelter-builds/refs/heads/main/shelter.js";
    hash = "sha256-iHnQ7e9J0gXWbN5qO/4850qg/Vq8u20eQO21w7o4/Z8=";
  };
  webkitgtk_4_1' = webkitgtk_4_1.override {
    enableGObjectAdditions = true;
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "vorion";
  version = "6.1.1";

  src = fetchFromGitHub {
    owner = "Zexolver";
    repo = "Vorion";
    rev = "v${finalAttrs.version}";
    hash = "sha256-r0U90mC9s2B0nB+Xq5o/sF9d/g7h5YJ/uX6G3A4+g/E=";
  };

  cargoHash = "sha256-mJ138nuqmUq/rI3nSsPVAcTL5E0vm8fIvw6G6EAzLWI=";

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_10;
    fetcherVersion = 3;
    hash = "sha256-ZbRNZZoEa4lpn4QJ9DrZiWICLdyWVRDCqlEceFjMiWE=";
  };

  cmakeDir = ".";
  cmakeBuildDir = "src-tauri/extension_webkit";
  dontUseCmakeConfigure = true;
  dontUseNinjaBuild = true;
  dontUseNinjaCheck = true;
  dontUseNinjaInstall = true;
  cmakeFlags = [
    "-GNinja"
  ];

  nativeBuildInputs = [
    pnpmConfigHook
    pnpm_10
    cargo-tauri.hook
    nodejs
    pkg-config
    yq-go
    wrapGAppsHook4
    desktop-file-utils
    cmake
    ninja
  ];

  buildInputs = [
    openssl
    webkitgtk_4_1'
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-rs
    gst_all_1.gst-plugins-ugly
    gst_all_1.gst-libav
    libnice
    glib-networking
    libsysprof-capture
    libayatana-appindicator
    pipewire
  ];

  postPatch = ''
    cp ${shelterJs} src-tauri/injection/shelter.js
    rm -rf updater || true

    sed -i '/Dorion Updater/d' src-tauri/injection/preinject.ts || true
    yq -iPo=json '
      .bundle.resources = (.bundle.resources | map(select(. != "updater*")))
    ' src-tauri/tauri.conf.json || true

    ln -s "$(pwd)/src" src-tauri/html

    substituteInPlace "$cargoDepsCopy"/*/libappindicator-sys-*/src/lib.rs \
      --replace-fail "libayatana-appindicator3.so.1" "${libayatana-appindicator}/lib/libayatana-appindicator3.so.1" || true
  '';

  configurePhase = ''
    runHook preConfigure
    cmakeConfigurePhase
    pnpmConfigHook
    runHook postConfigure
  '';

  tauriBuildFlags = [
    "--ignore-version-mismatches"
  ];

  buildPhase = ''
    ninjaBuildPhase
    cd ../..
    tauriBuildHook
  '';

  postInstall = ''
    mkdir -p "$out/lib/Vorion"
    ln -s "$out/lib/Vorion" "$out/lib/vorion"
    rm -rf "$out/lib/Vorion/injection"
    cp -r src-tauri/injection "$out/lib/Vorion" 2>/dev/null || true
    cp -r src "$out/lib/Vorion" 2>/dev/null || true

    mkdir -p "$out/lib/extension_webkit"
    cp src-tauri/extension_webkit/*.so "$out/lib/extension_webkit/" 2>/dev/null || true

    if [ -f "$out/bin/Dorion" ]; then
      mv "$out/bin/Dorion" "$out/bin/Vorion"
    fi

    desktop-file-edit \
      --set-comment "Tiny alternative Discord client (with WebRTC support)" \
      --set-key="Exec" --set-value="Vorion %U" \
      --set-key="TryExec" --set-value="Vorion" \
      --set-key="StartupWMClass" --set-value="Vorion" \
      --set-key="StartupNotify" --set-value="true" \
      --set-key="Categories" --set-value="Network;InstantMessaging;Chat;" \
      --set-key="Terminal" --set-value="false" \
      --set-key="MimeType" --set-value="x-scheme-handler/discord" \
      "$out/share/applications/Vorion.desktop" || true
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --set WEBKIT_DISABLE_COMPOSITING_MODE 1
      --set WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS 1
      --set WEBKIT_DISABLE_DMABUF_RENDERER 1
    )
  '';

  doCheck = false;

  env = {
    CI = "true";
    TAURI_RESOURCE_DIR = "${placeholder "out"}/lib";
  };

  meta = {
    homepage = "https://github.com/Zexolver/Vorion";
    description = "[LINUX ONLY] Fork of Dorion meant to package with its own WebRTC";
    license = lib.licenses.gpl3Only;
    mainProgram = "Vorion";
    platforms = lib.platforms.unix;
  };
})
