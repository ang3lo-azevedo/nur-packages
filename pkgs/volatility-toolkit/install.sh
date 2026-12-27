#!/usr/bin/env bash
# Installs vol, vol-analyze, vol-rs, volatility/vol3 and volshell without Nix.
# Sources, revisions and patches are the ones the Nix packages use.
set -euo pipefail

usage() {
	cat <<'EOF'
usage: install.sh [--uninstall]

Installs into ~/.local. Set PREFIX to change that.

  PREFIX       install root (default: ~/.local)
  PYTHON       Python 3 interpreter for Volatility 3 (default: python3)
  VOL3_VERSION Volatility 3 release (default: 2.28.2)
EOF
}

die() {
	echo "install.sh: $*" >&2
	exit 1
}

PREFIX=${PREFIX:-$HOME/.local}
PYTHON=${PYTHON:-python3}
VOL3_VERSION=${VOL3_VERSION:-2.28.2}

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
packages=$(dirname "$here")
sources=$(dirname "$packages")/_sources/generated.json
bin=$PREFIX/bin
root=$PREFIX/share/volatility-toolkit
commands=(vol vol-analyze vol-rs volatility vol3 volshell)
bash_completion=$PREFIX/share/bash-completion/completions/vol-analyze
zsh_completion=$PREFIX/share/zsh/site-functions/_vol-analyze

# Only commands this script wrote mention $root.
ours() { [[ ! -e $1 && ! -L $1 ]] || grep -qsF -- "$root" "$1"; }

case ${1:-} in
"") ;;
--uninstall)
	for c in "${commands[@]}"; do
		if ours "$bin/$c"; then rm -f "$bin/$c"; fi
	done
	rm -f "$bash_completion" "$zsh_completion"
	rm -rf "$root"
	echo "Removed. Symbols stay in ~/.local/share/volatility3."
	exit 0
	;;
-h | --help)
	usage
	exit 0
	;;
*)
	usage >&2
	exit 2
	;;
esac

((BASH_VERSINFO[0] >= 4)) || die "needs bash 4 or newer (macOS: brew install bash)"
for c in git curl tar patch awk strings "$PYTHON"; do
	command -v "$c" >/dev/null || die "missing command: $c"
done
"$PYTHON" -c 'import ensurepip, venv' 2>/dev/null || die "$PYTHON has no venv module (Debian/Ubuntu: apt install python3-venv)"
[[ -f $sources ]] || die "$sources not found, run this from a clone of nur-packages"
for c in "${commands[@]}"; do
	ours "$bin/$c" || die "$bin/$c already exists and is not from this script"
done

case $(uname -s)-$(uname -m) in
Linux-x86_64) platform=linux-x86_64 ;;
Linux-aarch64 | Linux-arm64) platform=linux-arm64 ;;
Darwin-arm64) platform=macos-arm64 ;;
Darwin-x86_64) platform=macos-x86_64 ;;
*) die "no vol-rs build for $(uname -s) $(uname -m)" ;;
esac

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

pin() {
	"$PYTHON" - "$sources" "$1" "$2" <<'EOF'
import json, sys
entry = json.load(open(sys.argv[1]))[sys.argv[2]]
print(entry["version"] if sys.argv[3] == "version" else entry["src"][sys.argv[3]])
EOF
}

# fetch NAME: checks out the pinned revision into $work/NAME
fetch() {
	local dir=$work/$1
	echo "Fetching $1"
	git init -q "$dir"
	git -C "$dir" fetch -q --depth 1 "https://github.com/$(pin "$1" owner)/$(pin "$1" repo)" "$(pin "$1" rev)"
	git -C "$dir" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

apply() { patch -s -p1 -d "$work/$1" <"$2"; }

sha256() {
	if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | awk '{ print $1 }'
}

# Built next to the old install and swapped in at the end, except for the
# virtual environment, whose scripts hold absolute paths.
new=$work/root
plugins=$new/plugins
mkdir -p "$new/libexec" "$plugins/windows" "$plugins/linux" "$bin"

version=$(pin vol-rs version)
archive=vol-rs-$version-$platform.tar.gz
url=https://github.com/daffainfo/vol-rs/releases/download/$version/$archive
echo "Fetching vol-rs $version"
curl -fsSL -o "$work/$archive" "$url"
expected=$(curl -fsSL "$url.sha256" | awk '{ print $1 }')
[[ $(sha256 "$work/$archive") == "$expected" ]] || die "checksum mismatch for $archive"
mkdir "$work/vol-rs"
tar -xzf "$work/$archive" -C "$work/vol-rs"
binary=$(find "$work/vol-rs" -type f -name vol-rs | head -1)
[[ -n $binary ]] || die "no vol-rs binary in $archive"
install -m 755 "$binary" "$new/libexec/vol-rs"
"$new/libexec/vol-rs" -h | bash "$here/scripts/list-plugins.sh" >"$new/vol-rs-plugins"
[[ -s $new/vol-rs-plugins ]] || die "vol-rs does not run here or lists no plugins"

for p in bitlocker fblock forensicxlab kevthehermit openssh-sessionkeys pypykatz; do
	fetch "volatility3-$p"
	if [[ -f $packages/volatility3-$p/volatility-2.x.patch ]]; then
		apply "volatility3-$p" "$packages/volatility3-$p/volatility-2.x.patch"
	fi
done
cp "$work/volatility3-bitlocker/bitlocker.py" "$plugins/windows/"
cp "$work"/volatility3-fblock/*.py "$plugins/windows/"
cp "$work"/volatility3-forensicxlab/{anydesk,keepass,prefetch}.py "$plugins/windows/"
cp "$work/volatility3-forensicxlab/inodes.py" "$plugins/linux/"
cp "$work"/volatility3-kevthehermit/vol3/*/*.py "$plugins/windows/"
cp "$work/volatility3-openssh-sessionkeys/volatility3/openssh_sessionkeys.py" "$plugins/linux/"
cp "$work/volatility3-pypykatz/vol_pypykatz.py" "$plugins/windows/pypykatz.py"

fetch volatility-toolkit
toolkit=$work/volatility-toolkit
# Same order as in default.nix
for p in bitlocker-scan credentials-scan extra-plugins completions json-report timeline-keepass symbol-fetch; do
	apply volatility-toolkit "$here/$p.patch"
done
bash "$here/scripts/fix-upstream.sh" "$toolkit/scripts/vol-analyze.sh"
install -m 755 "$toolkit/scripts/vol-analyze.sh" "$new/libexec/vol-analyze"
cp -R "$toolkit/docs" "$new/docs"

# The shim reads its paths from these placeholders
escape() { printf '%s' "$1" | sed 's/[&|\\]/\\&/g'; }
r=$(escape "$root")
sed \
	-e "s|@shell@|/usr/bin/env bash|" \
	-e "s|@plugins@|$r/vol-rs-plugins|" \
	-e "s|@vol@|$(escape "$bin")/vol-rs|" \
	-e "s|@vol3PluginDirs@|$r/plugins|" \
	-e "s|@vol3@|$r/venv/bin/vol|" \
	"$here/scripts/vol-shim.sh" >"$new/libexec/vol"
chmod 755 "$new/libexec/vol"

echo "Installing Volatility 3 $VOL3_VERSION"
rm -rf "$root"
mkdir -p "$(dirname "$root")"
cp -R "$new" "$root"
"$PYTHON" -m venv "$root/venv"
pip=("$root/venv/bin/python" -m pip install -q --disable-pip-version-check)
"${pip[@]}" "volatility3==$VOL3_VERSION" 'pycryptodome>=3.21,<5' jsonschema pypykatz
# No wheels for some Python versions, and only some plugins need them
for p in 'yara-python>=4.5.1,<5' 'capstone>=5.0.3,<6'; do
	"${pip[@]}" "$p" || echo "warning: could not install $p, plugins that need it will not load" >&2
done

# Linux symbols are looked up by kernel banner in this index
constants=$("$root/venv/bin/python" -c 'import volatility3.framework.constants as c; print(c.__file__)')
"$root/venv/bin/python" - "$constants" <<'EOF'
import sys
path = sys.argv[1]
text = open(path).read()
old = "REMOTE_ISF_URL = None"
if old not in text:
    sys.exit("install.sh: REMOTE_ISF_URL not found in " + path)
url = "https://raw.githubusercontent.com/Abyss-W4tcher/volatility3-symbols/master/banners/banners.json"
open(path, "w").write(text.replace(old, 'REMOTE_ISF_URL = "%s"' % url))
EOF

# command NAME: writes $bin/NAME from stdin, with ROOT and BIN set
command_file() {
	{
		echo '#!/usr/bin/env bash'
		printf 'ROOT=%q\nBIN=%q\n' "$root" "$bin"
		cat
	} >"$work/command"
	install -m 755 "$work/command" "$bin/$1"
}

# vol-rs and Volatility 3 share one symbol directory, so each build is
# downloaded once
command_file vol-rs <<'EOF'
export VOLRS_SYMBOL_PATH="${VOLRS_SYMBOL_PATH:+$VOLRS_SYMBOL_PATH:}${XDG_DATA_HOME:-$HOME/.local/share}/volatility3/symbols"
exec "$ROOT/libexec/vol-rs" "$@"
EOF
command_file vol <<'EOF'
export VOL3_BIN="$ROOT/venv/bin/vol"
exec "$ROOT/libexec/vol" "$@"
EOF
command_file vol-analyze <<'EOF'
export VOL3_CMD="$BIN/vol"
exec "$ROOT/libexec/vol-analyze" "$@"
EOF
for c in volatility vol3; do
	command_file "$c" <<'EOF'
exec "$ROOT/venv/bin/vol" -p "$ROOT/plugins" "$@"
EOF
done
command_file volshell <<'EOF'
exec "$ROOT/venv/bin/volshell" "$@"
EOF

mkdir -p "$(dirname "$bash_completion")" "$(dirname "$zsh_completion")"
install -m 644 "$toolkit/completions/vol-analyze.bash" "$bash_completion"
install -m 644 "$toolkit/completions/vol-analyze.zsh" "$zsh_completion"

echo "Installed ${commands[*]} in $bin"
case :$PATH: in
*:"$bin":*) ;;
*) echo "Add $bin to your PATH to use them." ;;
esac
