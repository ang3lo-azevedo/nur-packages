#!/usr/bin/env bash
# Repins default.nix to the latest Discord Phoenix Linux x86_64 distro
# tracked in https://update.sunbird.tools/discord.json.
#
# Needs: curl, jq, nix.
set -euo pipefail

nix="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/default.nix"
manifest_url="https://update.sunbird.tools/discord.json"

json="$(curl -fsSL "$manifest_url")"
distro="$(jq -ce '.distros["linux-x86_64"]' <<<"$json")"

version="$(jq -er '.version' <<<"$distro")"
url="$(jq -er '.url' <<<"$distro")"
sha256="$(jq -er '.sha256 // empty' <<<"$distro" || true)"

# the version already pinned means the hash is too, so skip re-downloading the asset
if [[ "$(sed -nE 's/^\s*version = "([^"]*)";.*/\1/p' "$nix")" == "$version" ]]; then
  echo "discord-phoenix: $version (unchanged)"
  exit 0
fi

if [[ -n ${sha256:-} ]]; then
  hash="$(nix hash convert --hash-algo sha256 --to sri "$sha256")"
else
  hash="$(nix store prefetch-file --json "$url" | jq -r .hash)"
fi

echo "discord-phoenix: $version"

sed -i -E \
  -e "s|(version = \")[^\"]*(\";)|\\1${version}\\2|" \
  -e "s|(url = \")[^\"]*(\";)|\\1${url}\\2|" \
  -e "s|(hash = \")[^\"]*(\";)|\\1${hash}\\2|" \
  "$nix"
