#!/usr/bin/env bash
# Fixes for the upstream vol-analyze.sh that do not fit a patch: they apply to
# every matching line. Shared by default.nix and install.sh.
# usage: fix-upstream.sh path/to/vol-analyze.sh
# shellcheck disable=SC2016 # $0 is matched literally in the upstream script
set -euo pipefail

script=$1
name_line='SCRIPT_NAME="$(basename "$0")"'
grep -qF -- "$name_line" "$script" || {
	echo "fix-upstream.sh: SCRIPT_NAME line not found in $script" >&2
	exit 1
}

# (( i++ )) returns 1 when i is 0, which aborts under set -e. The colors need
# $'...' to become escape characters. No sed -i: BSD and GNU disagree on it.
tmp=$(mktemp)
sed -E \
	-e 's/\(\([[:space:]]*[a-zA-Z0-9_]+\+\+[[:space:]]*\)\)/& || true/g' \
	-e "s/='\\\\033\\[/=\$'\\\\033[/" \
	-e 's/SCRIPT_NAME="\$\(basename "\$0"\)"/SCRIPT_NAME="vol-analyze"/' \
	"$script" >"$tmp"
cat "$tmp" >"$script"
rm -f "$tmp"
