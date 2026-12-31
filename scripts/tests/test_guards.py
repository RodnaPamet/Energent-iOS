"""Plants a violation of every guard, and a clean neighbour that must pass."""
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))
import guards  # noqa: E402

CORE = "Packages/Sources/CoreKit/A.swift"
SEAM = "Packages/Sources/TestSeamKit/A.swift"


def catalog(bg="Вятърен парк", en="Wind farm", key="k", source="bg"):
    texts = {language: {"stringUnit": {"state": "translated", "value": value}}
             for language, value in (("bg", bg), ("en", en)) if value is not None}
    return json.dumps({"sourceLanguage": source, "strings": {key: {"localizations": texts}}})


class GuardTests(unittest.TestCase):
    def run_check(self, check, files):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for path, text in files.items():
                (root / path).parent.mkdir(parents=True, exist_ok=True)
                (root / path).write_text(text, encoding="utf-8")
            return list(check(root))

    def fails(self, check, files):
        self.assertTrue(self.run_check(check, files), f"{check.__name__} missed {files}")

    def passes(self, check, files):
        self.assertEqual(self.run_check(check, files), [])

    def test_every_check_has_a_test(self):
        body = Path(__file__).read_text(encoding="utf-8")
        for check in guards.CHECKS:
            self.assertIn(f"self.fails(guards.{check.__name__},", body, check.__name__)

    def test_credentials(self):
        self.fails(guards.credentials, {"notes.md": "token ghp_" + "a1" * 20})
        self.passes(guards.credentials, {"notes.md": "a token starts with ghp_"})

    def test_company_paths(self):
        self.fails(guards.company_paths, {CORE: 'let p = "/api/c/x"'})
        self.passes(guards.company_paths, {
            CORE: '// "/api/c/x"\nlet p = "/api/config"', "Packages/Sources/CoreKit/CompanyPath.swift": '"/api/c/"'})

    def test_words_outside_catalogs(self):
        self.fails(guards.words_outside_catalogs, {CORE: 'let t = "Цена"'})
        self.fails(guards.words_outside_catalogs, {CORE: 'let u = "https://a.bg"; let t = "Цена"'})
        self.passes(guards.words_outside_catalogs, {
            CORE: '/* «Цена» /* вложен */ */\nlet a = 1 // Цена', "Packages/Tests/CoreKitTests/T.swift": '"Цена"'})

    def test_catalogs(self):
        file = "Packages/Sources/CoreKit/Resources/Localizable.xcstrings"
        self.passes(guards.catalogs, {file: catalog()})
        self.passes(guards.catalogs, {file: catalog(en="A solar farm of 400 kW")})
        self.fails(guards.catalogs, {file: catalog(bg=None)})
        self.fails(guards.catalogs, {file: catalog(bg=" ")})
        self.fails(guards.catalogs, {file: catalog(en=None)})
        self.fails(guards.catalogs, {file: catalog(bg="Price", en="Price")})
        self.fails(guards.catalogs, {file: catalog(source="en")})
        for word in ("Your farm", "Farmers", "Islestone project", "Spray record", "Crop"):
            self.fails(guards.catalogs, {file: catalog(en=word)})
        for word in ("Вашето стопанство", "Пръскане", "Агрент", "Култура"):
            self.fails(guards.catalogs, {file: catalog(bg=word)})
        self.passes(guards.catalogs, {file: catalog("English", "English", key="language.name.en")})
        plural = json.loads(catalog())
        plural["strings"]["k"]["localizations"]["bg"] = {"variations": {"plural": {
            "one": {"stringUnit": {"value": "%lld парк"}}, "other": {"stringUnit": {"value": ""}}}}}
        self.fails(guards.catalogs, {file: json.dumps(plural)})

    def test_inherited_names(self):
        self.fails(guards.inherited_names, {CORE: "let tenantID = 1"})
        self.fails(guards.inherited_names, {"project.yml": "id: bg.agrent.app"})
        self.passes(guards.inherited_names, {CORE: "let companyId = 1", "provenance/manifest.json": '"FarmPath"'})

    def test_seam_is_debug_only(self):
        self.fails(guards.seam_is_debug_only, {SEAM: "import Foundation\n#if DEBUG\nenum A {}\n#endif"})
        self.fails(guards.seam_is_debug_only, {SEAM: "#if DEBUG\nenum A {}\n#endif\nenum B {}\n#if DEBUG\n#endif"})
        self.fails(guards.seam_is_debug_only, {SEAM: "#if DEBUG\nenum A {}\n#else\nenum B {}\n#endif"})
        self.passes(guards.seam_is_debug_only, {SEAM: "// note\n#if DEBUG\n#if os(iOS)\nenum A {}\n#endif\n#endif\n"})
        app = "Energent/App.swift"
        self.fails(guards.seam_is_debug_only, {app: "import TestSeamKit"})
        self.fails(guards.seam_is_debug_only, {app: "#if DEBUG\n#else\nimport TestSeamKit\n#endif"})
        self.passes(guards.seam_is_debug_only, {app: "#if DEBUG\nimport TestSeamKit\n#endif"})

    def test_kit_direction(self):
        self.fails(guards.kit_direction, {CORE: "import DesignKit"})
        self.fails(guards.kit_direction, {CORE: "public import struct AuthKit.Session"})
        self.fails(guards.kit_direction, {"Packages/Sources/PlantKit/A.swift": "import CoreKit"})
        self.passes(guards.kit_direction, {SEAM: "import CoreKit\nimport Foundation"})

    def test_no_binary_fractions(self):
        self.fails(guards.no_binary_fractions, {CORE: "struct P: Decodable { let price: Double }"})
        self.passes(guards.no_binary_fractions, {CORE: "struct P: Decodable { let price: WireDecimal } // not Double"})

    def test_requests_are_stamped(self):
        self.fails(guards.requests_are_stamped, {CORE: "var r = URLRequest(url: u)\nsend(r)"})
        self.fails(guards.requests_are_stamped, {CORE: "send(URLRequest(url: u))"})
        self.fails(guards.requests_are_stamped, {CORE: "var r = URLRequest(url: u)\nClientHeader.stamp(&other)"})
        self.passes(guards.requests_are_stamped, {
            CORE: "var r = URLRequest(\n  url: f(u),\n  timeoutInterval: 15\n)\nClientHeader.stamp(&r)"})

    def test_generated_files(self):
        self.fails(guards.generated_files, {"Energent.xcodeproj/project.pbxproj": ""})
        self.passes(guards.generated_files, {"Energent.xcodeproj/project.pbxproj": "", ".gitignore": "Energent.xcodeproj/"})

    def test_outside_packages(self):
        row = {"name": "x", "url": "https://github.com/a/x", "version": "1.0.0", "licence": "MIT",
               "checkedBy": "a session", "checkedOn": "2026-12-31"}
        register = "docs/licences/software.json"
        pins = {"pins": [{"location": "https://github.com/a/x.git", "state": {"version": "1.0.0"}}]}
        self.fails(guards.outside_packages, {"project.yml": "    url: https://github.com/a/x\n"})
        self.fails(guards.outside_packages, {"Package.resolved": json.dumps(pins)})
        self.fails(guards.outside_packages, {"Package.resolved": json.dumps(pins),
                                             register: json.dumps([{**row, "version": "2.0.0"}])})
        self.fails(guards.outside_packages, {register: json.dumps([{**row, "licence": ""}])})
        self.passes(guards.outside_packages, {"Package.resolved": json.dumps(pins), register: json.dumps([row])})

    def test_provenance(self):
        row = {"target": CORE, "repository": "r", "source": "s", "commit": "a" * 40, "sha256": "b" * 64, "verdict": "port"}
        file = "provenance/manifest.json"
        self.fails(guards.provenance, {CORE: ""})
        self.fails(guards.provenance, {file: json.dumps({"files": [row]})})
        self.fails(guards.provenance, {CORE: "", file: json.dumps({"files": [{**row, "commit": "abc"}]})})
        self.passes(guards.provenance, {CORE: "", file: json.dumps({"files": [row]})})

    def test_pinned_actions(self):
        file = ".github/workflows/ci.yml"
        self.fails(guards.pinned_actions, {file: "  - uses: actions/checkout@v7"})
        self.passes(guards.pinned_actions, {file: f"  - uses: actions/checkout@{'a' * 40} # v7.0.1"})

    def test_an_empty_tree_does_not_pass(self):
        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(guards.main(Path(folder)), 1)


if __name__ == "__main__":
    unittest.main()
