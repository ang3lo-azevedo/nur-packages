#!/usr/bin/env bash
# Repins default.nix to the latest Discord Phoenix Linux x86_64 AppImage
# published on https://sunbird.tools/.
#
# Sunbird tracks Discord Phoenix desktop builds from a third-party mirror
# (dl.redeem.saarland) and publishes verified builds on https://sunbird.tools/
# and sunbird-tools/site.
#
# Needs: curl, jq, nix.
set -euo pipefail

nix="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/default.nix"
site="https://sunbird.tools"

# 1. Fetch latest Linux x64 download URL from sunbird.tools (with fallback to site repo)
html="$(curl -fsSL "$site/" 2>/dev/null || true)"
url="$(echo "$html" | grep -oP 'https?://[^\s"<>]+/desktop/[^/]+/linux-x64\.AppImage' | head -n 1 || true)"

if [[ -z ${url:-} ]]; then
  path="$(curl -fsSL https://raw.githubusercontent.com/sunbird-tools/site/main/src/lib/discord.ts 2>/dev/null | grep -oP "path:\s*'\Kdesktop/[^/]+/linux-x64\.AppImage" | head -n 1 || true)"
  if [[ -n ${path:-} ]]; then
    url="https://dl.redeem.saarland/$path"
  fi
fi

[[ -n ${url:-} ]] || {
  echo "no Discord Phoenix Linux AppImage URL found on $site" >&2
  exit 1
}

version="$(echo "$url" | sed -E 's|.*/desktop/([^/]+)/.*|\1|')"
[[ -n ${version:-} ]] || {
  echo "could not parse version from $url" >&2
  exit 1
}

# 2. Prefetch file to calculate the SRI hash
hash="$(nix store prefetch-file --json "$url" | jq -r .hash)"

echo "discord-phoenix: $version"

# 3. Update default.nix
sed -i -E \
  -e "s|(version = \")[^\"]*(\";)|\1${version}\2|" \
  -e "s|(url = \")[^\"]*(\";)|\1${url}\2|" \
  -e "s|(hash = \")[^\"]*(\";)|\1${hash}\2|" \
  "$nix"
