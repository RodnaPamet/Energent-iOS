#!/usr/bin/env python3
"""The record of files taken from our other repositories.

    provenance.py render            write PROVENANCE.md from the manifest
    provenance.py render --check    fail when it is out of date
    provenance.py drift             list files that changed at their source since

`provenance/manifest.json` is the one list. `drift` reads the public source
repositories and never fails: a change upstream is something to read, and a
security fix something to port the same day.
"""
import hashlib
import json
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).parent.parent
MANIFEST = ROOT / "provenance/manifest.json"
PAGE = ROOT / "PROVENANCE.md"


def rows():
    return json.loads(MANIFEST.read_text(encoding="utf-8"))["files"]


def page():
    lines = [
        "# Provenance", "",
        "Files that came from our other repositories. Made from `provenance/manifest.json` by",
        "`python3 scripts/provenance.py render`; do not edit it by hand.", "",
        "`port`: copied, names changed. `adapt`: copied, then changed as noted. `pattern`: read, and written new.", "",
        "| File | Source | Commit | Verdict | What changed |", "|---|---|---|---|---|",
    ]
    for row in sorted(rows(), key=lambda row: (row["target"], row["source"])):
        lines.append(f"| `{row['target']}` | `{row['repository']}: {row['source']}` | `{row['commit'][:12]}` "
                     f"| {row['verdict']} | {row['change']} |")
    return "\n".join(lines) + "\n"


def drift():
    changed, unread = [], []
    for row in rows():
        address = f"https://raw.githubusercontent.com/{row['repository']}/HEAD/{row['source']}"
        try:
            with urllib.request.urlopen(address, timeout=30) as answer:
                now = hashlib.sha256(answer.read()).hexdigest()
        except urllib.error.HTTPError as error:
            (changed if error.code == 404 else unread).append(f"{row['source']}: HTTP {error.code}")
            continue
        except OSError as error:
            unread.append(f"{row['source']}: {error}")
            continue
        if now != row["sha256"]:
            changed.append(f"`{row['repository']}: {row['source']}`, used in `{row['target']}`")
    print(f"{len(rows())} files, {len(changed)} changed at the source, {len(unread)} not read")
    print("\n".join(f"- {line}" for line in changed + [f"not read: {line}" for line in unread]))


def main(arguments):
    if arguments[:1] == ["drift"]:
        drift()
    elif arguments == ["render"]:
        PAGE.write_text(page(), encoding="utf-8")
    elif arguments == ["render", "--check"]:
        if not PAGE.exists() or PAGE.read_text(encoding="utf-8") != page():
            print("::error::PROVENANCE.md is out of date: run python3 scripts/provenance.py render")
            return 1
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
