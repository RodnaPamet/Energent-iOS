#!/usr/bin/env python3
"""Checks of the source tree that the compiler cannot make.

    python3 scripts/guards.py            check this repository
    python3 scripts/guards.py <folder>   check another tree (used by the tests)

Each check yields one line per problem. scripts/tests/test_guards.py plants a
violation of every one. Standard library only, so it runs on a bare runner.
"""
import json
import re
import sys
from pathlib import Path

KITS = {
    # Which kits a kit may import. CoreKit imports none.
    "CoreKit": set(),
    "TestSeamKit": {"CoreKit"},
    "DesignKit": {"CoreKit"},
    "AuthKit": {"CoreKit", "DesignKit"},
    "CoreKitTesting": {"CoreKit"},
}
SEAM_NAMES = r"\b(UITestSeam|FixtureURLProtocol|FixtureCatalogue|TestSeamKit)\b"

INHERITED = [
    "bg.agrent.app", "app.agrent.bg", "x-agrent", "/api/t/", "farmId", "tenantId",
    "FarmPath", "FarmStore", "FarmGate", "FarmModules", "ActiveFarm", "AgrentTheme", "AgrentColor",
]
# Files that name the source products on purpose.
MAY_NAME_SOURCES = {
    "scripts/guards.py", "scripts/tests/test_guards.py", "provenance/manifest.json", "PROVENANCE.md",
}

# Words of other products in texts a person reads. "wind farm" and "solar farm"
# are ordinary English and pass.
FOREIGN_WORDS = [
    r"inflect", r"islestone", r"agrent", r"агрент",
    r"(?<!wind )(?<!solar )\bfarm(s|er|ers|ing)?\b",
    r"\bcrops?\b", r"\bharvest", r"\bspray", r"\bsowing\b", r"\btillage\b", r"\bfertili[sz]er", r"\bwheat\b",
    r"земедел", r"фермер", r"стопанств", r"\bпосев", r"\bкултур", r"\bпръскан", r"\bторен",
    r"\bжътва", r"\bсеитб", r"\bпшениц", r"\bорач", r"\bоран",
]

# Texts that are the same in both languages on purpose, each with its reason.
SAME_IN_BOTH = {
    "language.name.bg": "a language is named in itself",
    "language.name.en": "a language is named in itself",
}

SKIP_DIRS = {".git", ".build", ".swiftpm", "DerivedData", "__pycache__", "node_modules"}


def files(root, *patterns):
    for pattern in patterns:
        for path in sorted(root.rglob(pattern)):
            if path.is_file() and not SKIP_DIRS & set(path.relative_to(root).parts):
                yield path


def name(root, path):
    return path.relative_to(root).as_posix()


def without_comments(source):
    """Swift source with comments blanked and line numbers kept.

    Reads strings, so `//` inside an address is not taken for a comment.
    """
    out, i, n = [], 0, len(source)
    while i < n:
        two = source[i:i + 2]
        if two == "//":
            while i < n and source[i] != "\n":
                i += 1
        elif two == "/*":
            depth = 0
            while i < n:
                if source[i:i + 2] == "/*":
                    depth, i = depth + 1, i + 2
                elif source[i:i + 2] == "*/":
                    depth, i = depth - 1, i + 2
                    if depth == 0:
                        break
                else:
                    if source[i] == "\n":
                        out.append("\n")
                    i += 1
        elif source[i] == '"' or (source[i] == "#" and re.match(r'#+"', source[i:])):
            hashes = len(source[i:]) - len(source[i:].lstrip("#"))
            quote = '"""' if source.startswith('"""', i + hashes) else '"'
            end, start = quote + "#" * hashes, i
            i += hashes + len(quote)
            while i < n and not source.startswith(end, i):
                i += 2 if source[i] == "\\" and not hashes else 1
                if quote == '"' and i < n and source[i] == "\n":
                    break
            i = min(i + len(end), n)
            out.append(source[start:i])
        else:
            out.append(source[i])
            i += 1
    return "".join(out)


def swift_sources(root):
    """Shipped Swift: packages and app, without tests."""
    for path in files(root, "*.swift"):
        parts = path.relative_to(root).parts
        if "Tests" not in parts and path.name != "Package.swift":
            yield path, path.read_text(encoding="utf-8")


def lines_matching(code, pattern):
    for number, line in enumerate(code.split("\n"), 1):
        if re.search(pattern, line):
            yield number


# --- the checks -----------------------------------------------------------

def credentials(root):
    shapes = r"github_pat_\w{20,}|gh[pousr]_[A-Za-z0-9]{30,}|eyJ[\w-]{20,}\.[\w-]{20,}\.|-----BEGIN [A-Z ]*PRIVATE KEY"
    for path in files(root, "*"):
        try:
            text = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        for number in lines_matching(text, shapes):
            yield f"{name(root, path)}:{number}: looks like a credential"


def company_paths(root):
    for path, source in swift_sources(root):
        if path.name != "CompanyPath.swift":
            for number in lines_matching(without_comments(source), r'/api/c(/|")'):
                yield f"{name(root, path)}:{number}: only CompanyPath may write a company path"


def words_outside_catalogs(root):
    for path, source in swift_sources(root):
        for number in lines_matching(without_comments(source), r"[А-Яа-яЍѝ]"):
            yield f"{name(root, path)}:{number}: a word for a person belongs in a String Catalog"


def catalogs(root):
    for path in files(root, "*.xcstrings"):
        where = name(root, path)
        catalog = json.loads(path.read_text(encoding="utf-8"))
        if catalog.get("sourceLanguage") != "bg":
            yield f"{where}: the source language must be bg"
        for key, entry in catalog.get("strings", {}).items():
            texts = {language: list(units(node)) for language, node in entry.get("localizations", {}).items()}
            for language, title in (("bg", "Bulgarian"), ("en", "English")):
                if not texts.get(language) or not all(text.strip() for text in texts[language]):
                    yield f"{where}: {key}: no {title} text"
            if texts.get("bg") and texts.get("bg") == texts.get("en") and key not in SAME_IN_BOTH:
                yield f"{where}: {key}: the Bulgarian text equals the English one"
            for text in sum(texts.values(), []):
                for word in FOREIGN_WORDS:
                    if re.search(word, text, re.IGNORECASE):
                        yield f"{where}: {key}: a word of another product: {text!r}"


def units(node):
    """Every text under a localization, plural and device variations included."""
    if isinstance(node, dict):
        if "stringUnit" in node:
            yield node["stringUnit"].get("value", "")
        for key, child in node.items():
            if key != "stringUnit":
                yield from units(child)


def inherited_names(root):
    for path in files(root, "*.swift", "*.yml", "*.yaml", "*.json", "*.xcstrings", "*.plist", "*.entitlements",
                      "*.xcprivacy", "*.sh", "*.py"):
        if name(root, path) in MAY_NAME_SOURCES:
            continue
        for number, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1):
            for old in INHERITED:
                if old.lower() in line.lower():
                    yield f"{name(root, path)}:{number}: inherited name {old}"


def seam_is_debug_only(root):
    for path, source in swift_sources(root):
        code = without_comments(source)
        if "TestSeamKit" in path.parts:
            lines = [line.strip() for line in code.split("\n") if line.strip()]
            if not lines or lines[0] != "#if DEBUG" or lines[-1] != "#endif" or depth_reaches_zero(lines[:-1]):
                yield f"{name(root, path)}: the whole file must be inside #if DEBUG"
            continue
        stack = []
        for number, line in enumerate(code.split("\n"), 1):
            word = line.strip()
            if word.startswith("#if"):
                stack.append(word == "#if DEBUG")
            elif word.startswith(("#else", "#elseif")) and stack:
                stack[-1] = False
            elif word.startswith("#endif") and stack:
                stack.pop()
            elif re.search(SEAM_NAMES, line) and not any(stack):
                yield f"{name(root, path)}:{number}: the test seam is named outside #if DEBUG"


def depth_reaches_zero(lines):
    depth = 0
    for line in lines:
        depth += line.startswith("#if") - line.startswith("#endif")
        if depth == 0 or (depth == 1 and line.startswith("#else")):
            return True
    return False


def kit_direction(root):
    for path, source in swift_sources(root):
        parts = path.relative_to(root).parts
        if parts[:2] != ("Packages", "Sources"):
            continue
        kit = parts[2]
        if kit not in KITS:
            yield f"{name(root, path)}: {kit} is not in the list of kits"
            continue
        imports = re.findall(r"^\s*(?:@\w+\s+)*(?:\w+\s+)?import\s+(?:\w+\s+)?(\w+)", without_comments(source), re.M)
        for other in sorted(set(imports) & set(KITS)):
            if other != kit and other not in KITS[kit]:
                yield f"{name(root, path)}: {kit} may not import {other}"


def no_binary_fractions(root):
    for path, source in swift_sources(root):
        code = without_comments(source)
        if re.search(r"\b(Decodable|Encodable|Codable)\b", code):
            for number in lines_matching(code, r"\b(Double|Float|CGFloat)\b"):
                yield f"{name(root, path)}:{number}: money and quantities on the wire are Decimal"


def requests_are_stamped(root):
    for path, source in swift_sources(root):
        lines = without_comments(source).split("\n")
        for index, line in enumerate(lines):
            if "URLRequest(" not in line:
                continue
            made = re.search(r"(\w+)\s*(?::\s*URLRequest\s*)?=\s*URLRequest\(", line)
            depth, end = 0, index
            for end in range(index, len(lines)):
                text = lines[end][lines[end].index("URLRequest("):] if end == index else lines[end]
                depth += text.count("(") - text.count(")")
                if depth <= 0:
                    break
            after = [text.strip() for text in lines[end + 1:end + 4]]
            if not made or not any(text.startswith(f"ClientHeader.stamp(&{made[1]})") for text in after):
                yield f"{name(root, path)}:{index + 1}: a request without the client headers"


def generated_files(root):
    for path in root.rglob("*"):
        relative = path.relative_to(root)
        if relative.parts[0] in SKIP_DIRS:
            continue
        if path.suffix == ".xcodeproj" or relative.as_posix() in ("Energent/Info.plist", "Energent/Energent.entitlements"):
            if not ignored(root, relative.as_posix()):
                yield f"{relative.as_posix()}: a generated file must stay out of Git"


def ignored(root, path):
    ignore = root / ".gitignore"
    entries = ignore.read_text(encoding="utf-8").split("\n") if ignore.exists() else []
    return path in [entry.rstrip("/") for entry in entries]


def outside_packages(root):
    register = root / "docs/licences/software.json"
    rows = json.loads(register.read_text(encoding="utf-8")) if register.exists() else []
    known = {}
    for row in rows:
        missing = [field for field in ("name", "url", "version", "licence", "checkedBy", "checkedOn") if not row.get(field)]
        if missing:
            yield f"docs/licences/software.json: {row.get('name', '?')} has no {', '.join(missing)}"
        known[repository(row.get("url", ""))] = row
    used = {}
    for path in files(root, "Package.swift", "project.yml"):
        for address in re.findall(r"url:\s*\"?(https://[^\s\",)]+)", path.read_text(encoding="utf-8")):
            used.setdefault(repository(address), (name(root, path), None))
    for path in files(root, "Package.resolved"):
        for pin in json.loads(path.read_text(encoding="utf-8")).get("pins", []):
            state = pin.get("state", {})
            used[repository(pin["location"])] = (name(root, path), state.get("version") or state.get("revision"))
    for address, (where, version) in sorted(used.items()):
        row = known.get(address)
        if not row:
            yield f"{where}: {address} has no row in docs/licences/software.json"
        elif version and version not in (row.get("version"), row.get("revision")):
            yield f"{where}: {address} is at {version}, the register has {row.get('version')}"


def repository(address):
    return re.sub(r"\.git$", "", address.strip().lower().rstrip("/"))


def provenance(root):
    manifest = root / "provenance/manifest.json"
    if not manifest.exists():
        yield "provenance/manifest.json is missing"
        return
    for row in json.loads(manifest.read_text(encoding="utf-8"))["files"]:
        target = row.get("target", "?")
        if row.get("verdict") not in ("port", "adapt", "pattern"):
            yield f"provenance: {target}: verdict must be port, adapt or pattern"
        if not re.fullmatch(r"[0-9a-f]{40}", row.get("commit", "")) or not re.fullmatch(r"[0-9a-f]{64}", row.get("sha256", "")):
            yield f"provenance: {target}: a full commit and a SHA-256 are needed"
        if not row.get("source") or not row.get("repository"):
            yield f"provenance: {target}: no source"
        if not (root / target).is_file():
            yield f"provenance: {target}: no such file"


def pinned_actions(root):
    for path in files(root / ".github", "*.yml") if (root / ".github").exists() else []:
        for number, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1):
            used = re.search(r"uses:\s*(\S+)", line)
            if used and not used[1].startswith("./") and not re.search(r"@[0-9a-f]{40}$", used[1]):
                yield f"{name(root, path)}:{number}: {used[1]} is not pinned to a commit"


CHECKS = [
    credentials, company_paths, words_outside_catalogs, catalogs, inherited_names, seam_is_debug_only,
    kit_direction, no_binary_fractions, requests_are_stamped, generated_files, outside_packages, provenance,
    pinned_actions,
]


def main(root):
    # A check of nothing passes too, so say what was read.
    sources = sum(1 for _ in swift_sources(root))
    texts = sum(len(json.loads(p.read_text(encoding="utf-8")).get("strings", {})) for p in files(root, "*.xcstrings"))
    print(f"{len(CHECKS)} checks over {sources} Swift files and {texts} texts")
    if not sources or not texts:
        print("::error::nothing to check: is this the root of the repository?")
        return 1
    problems = [f"{check.__name__}: {problem}" for check in CHECKS for problem in check(root)]
    for problem in problems:
        print(f"::error::{problem}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).parent.parent).resolve()))
