#!/usr/bin/env python3
"""Build every package the new _sources change and undo the updates that break one.

Usage: test-updated-packages.py OLD_SOURCES
Run from the repository root, with nixpkgs on NIX_PATH.
"""

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path.cwd()
SOURCES = ROOT / "_sources"
RESTORE = ROOT / "scripts/restore-failed-sources.py"
MIN_FREE = 8 * 1024**3

# tryEval skips what nixpkgs refuses (insecure, broken) here as it does in ci.nix
EVAL = """
let
  packages = import ./default.nix {};
  drv = p: builtins.tryEval (if (p.type or null) == "derivation" then p.drvPath else null);
in builtins.mapAttrs (_: p: let d = drv p; in if d.success then d.value else null) packages
"""


def drv_paths(tree):
    out = subprocess.run(
        ["nix-instantiate", "--eval", "--strict", "--json", "-E", EVAL],
        cwd=tree, check=True, stdout=subprocess.PIPE, text=True,
    ).stdout
    return {name: drv for name, drv in json.loads(out).items() if drv}


def old_drv_paths(old_sources):
    with tempfile.TemporaryDirectory() as tmp:
        tree = Path(tmp) / ROOT.name
        shutil.copytree(ROOT, tree, symlinks=True, ignore=shutil.ignore_patterns(".git", "_sources"))
        shutil.copytree(old_sources, tree / "_sources")
        return drv_paths(tree)


def changed_sources(old_sources):
    old = json.loads((old_sources / "generated.json").read_text())
    new = json.loads((SOURCES / "generated.json").read_text())
    return {name for name in new if name in old and new[name] != old[name]}


def sources_of(package, names):
    listing = (ROOT / "default.nix").read_text()
    path = re.search(rf"^  {re.escape(package)} = pkgs\.callPackage \./pkgs/([\w.-]+)", listing, re.M)
    if not path:
        return set()
    text = (ROOT / "pkgs" / path[1] / "default.nix").read_text()
    return {n for n in names if re.search(rf"\.{re.escape(n)}(?![\w-])", text)}


def builds(drv):
    if shutil.disk_usage("/nix/store").free < MIN_FREE and os.environ.get("CI"):
        subprocess.run(["nix-collect-garbage"], stdout=subprocess.DEVNULL, check=False)
    result = subprocess.run(["nix-store", "--realise", "--timeout", "3600", drv], stdout=subprocess.DEVNULL)
    return result.returncode == 0


def main():
    old_sources = Path(sys.argv[1]).resolve()
    os.environ["NIXPKGS_ALLOW_UNFREE"] = "1"
    before = old_drv_paths(old_sources)
    tested = {}

    # Undoing one update can change other packages, so repeat until nothing is untested
    while True:
        after = drv_paths(ROOT)
        updated = {n: d for n, d in after.items() if before.get(n) != d}
        for name, drv in sorted(updated.items()):
            if drv not in tested:
                print(f"::group::{name}", flush=True)
                tested[drv] = builds(drv)
                print(f"::endgroup::\n{name}: {'ok' if tested[drv] else 'FAILED'}", flush=True)

        failed = [n for n, d in updated.items() if not tested[d]]
        names = changed_sources(old_sources)
        undo = set().union(*(sources_of(n, names) for n in failed))
        if not undo:
            for name in failed:
                print(f"::warning::{name} does not build and no updated source of its own explains it")
            return
        subprocess.run(
            [sys.executable, RESTORE, old_sources, SOURCES, ROOT / "nvfetcher.toml", *sorted(undo)],
            check=True,
        )


main()
