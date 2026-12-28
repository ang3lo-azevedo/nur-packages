#!/usr/bin/env python3
"""Put back the _sources entries nvfetcher dropped because their fetch failed.

Usage: restore-failed-sources.py OLD_SOURCES NEW_SOURCES NVFETCHER_TOML [NAME...]
Names given are put back as well, even though they were fetched.
"""

import json
import re
import shutil
import sys
import tomllib
from pathlib import Path

ENTRY = re.compile(r"^  (\S+) = \{\n.*?^  \};\n", re.M | re.S)


def main():
    old, new, config = map(Path, sys.argv[1:4])
    rejected = set(sys.argv[4:])
    wanted = tomllib.loads(config.read_text())
    old_json = json.loads((old / "generated.json").read_text())
    new_json = json.loads((new / "generated.json").read_text())
    failed = sorted(
        n for n in old_json if n in wanted and (n not in new_json or n in rejected)
    )
    if not failed:
        return

    old_nix = (old / "generated.nix").read_text()
    new_nix = (new / "generated.nix").read_text()
    entries = {m[1]: m[0] for m in ENTRY.finditer(new_nix)}
    previous = {m[1]: m[0] for m in ENTRY.finditer(old_nix)}
    header = new_nix[: ENTRY.search(new_nix).start()]

    for name in failed:
        print(f"::warning::{name} failed to update, keeping {old_json[name]['version']}")
        new_json[name] = old_json[name]
        entries[name] = previous[name]
        # Lock files nvfetcher extracted next to the generated files
        for extracted in re.findall(r'\./\. \+ "/([^/"]+)/', previous[name]):
            shutil.copytree(old / extracted, new / extracted, dirs_exist_ok=True)

    (new / "generated.nix").write_text(
        header + "".join(entries[n] for n in sorted(entries)) + "}\n"
    )
    (new / "generated.json").write_text(
        json.dumps(new_json, indent=4, sort_keys=True, ensure_ascii=False)
    )


main()
