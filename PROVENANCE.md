# Provenance

Files that came from our other repositories. Made from `provenance/manifest.json` by
`python3 scripts/provenance.py render`; do not edit it by hand.

`port`: copied, names changed. `adapt`: copied, then changed as noted. `pattern`: read, and written new.

| File | Source | Commit | Verdict | What changed |
|---|---|---|---|---|
| `.github/scripts/pick-simulator.py` | `RodnaPamet/agrent-ios: .github/scripts/pick-simulator.py` | `3984c0100888` | adapt | Leaves out runtimes made for one device |
| `.github/workflows/ci.yml` | `RodnaPamet/agrent-ios: .github/workflows/ci.yml` | `3984c0100888` | adapt | Two jobs; the guards moved to scripts/guards.py |
| `Packages/Sources/CoreKit/AppVersion.swift` | `RodnaPamet/agrent-ios: Agrent/Core/AppVersion.swift` | `3984c0100888` | port | Comments shortened |
| `Packages/Sources/CoreKit/ClientHeader.swift` | `RodnaPamet/agrent-ios: Agrent/API/ClientHeader.swift` | `3984c0100888` | adapt | New header names; the contract starts at 1 |
| `Packages/Sources/CoreKit/CompanyPath.swift` | `RodnaPamet/agrent-ios: Agrent/API/FarmPath.swift` | `3984c0100888` | adapt | Company for farm; the company is always named by the caller; the slug is encoded |
| `Packages/Sources/CoreKit/KeyedAttempt.swift` | `RodnaPamet/agrent-ios: Agrent/Core/KeyedAttempt.swift` | `3984c0100888` | port | Comments shortened |
| `Packages/Sources/CoreKit/LenientEnum.swift` | `RodnaPamet/agrent-ios: Agrent/Core/LenientEnum.swift` | `3984c0100888` | port | Comments shortened |
| `Packages/Sources/CoreKit/LoadState.swift` | `RodnaPamet/agrent-ios: Agrent/Core/LoadState.swift` | `3984c0100888` | adapt | A longest age for every kept value, and the state out of date |
| `Packages/Sources/CoreKit/Log.swift` | `RodnaPamet/agrent-ios: Agrent/Diagnostics/Log.swift` | `3984c0100888` | adapt | New subsystem; the parts about requests and errors come with the client |
| `Packages/Sources/CoreKit/NoURLCache.swift` | `RodnaPamet/agrent-ios: Agrent/Core/NoURLCache.swift` | `3984c0100888` | adapt | Map tiles left out |
| `Packages/Sources/CoreKit/PagedResponse.swift` | `RodnaPamet/agrent-ios: Agrent/API/PagedResponse.swift` | `3984c0100888` | port | Comments shortened |
| `Packages/Sources/CoreKit/URLEscape.swift` | `RodnaPamet/agrent-ios: Agrent/API/URLEscape.swift` | `3984c0100888` | port | Comments shortened |
| `Packages/Sources/CoreKit/WireDate.swift` | `RodnaPamet/agrent-ios: Agrent/Design/BgDate.swift` | `3984c0100888` | adapt | Only reading and writing for the wire; a day is three numbers and starts in Sofia |
| `Packages/Sources/CoreKit/WireDecimal.swift` | `RodnaPamet/agrent-ios: Agrent/API/WireDecimal.swift` | `3984c0100888` | adapt | Writing for a person moves to DesignKit; the whole text is checked when decoding too |
| `Packages/Sources/CoreKit/WriteOutcome.swift` | `RodnaPamet/agrent-ios: Agrent/Core/WriteOutcome.swift` | `3984c0100888` | port | Comments shortened |
| `Packages/Sources/TestSeamKit/FixtureCatalogue.swift` | `RodnaPamet/agrent-ios: Agrent/Debug/FixtureCatalogue.swift` | `3984c0100888` | pattern | Written new: a type the app fills, and the decision about an answer |
| `Packages/Sources/TestSeamKit/FixtureURLProtocol.swift` | `RodnaPamet/agrent-ios: Agrent/Debug/FixtureURLProtocol.swift` | `3984c0100888` | adapt | The app supplies the catalogue |
| `Packages/Sources/TestSeamKit/UITestSeam.swift` | `RodnaPamet/agrent-ios: Agrent/Debug/UITestSeam.swift` | `3984c0100888` | adapt | New arguments; only the switch and the no-signal mode |
| `Packages/Tests/CoreKitTests/ClientHeaderTests.swift` | `RodnaPamet/agrent-ios: Tests/AppVersionTests.swift` | `3984c0100888` | adapt | Shortened |
| `Packages/Tests/CoreKitTests/ClientHeaderTests.swift` | `RodnaPamet/agrent-ios: Tests/ClientHeaderTests.swift` | `3984c0100888` | adapt | The scan for unstamped requests is in scripts/guards.py |
| `Packages/Tests/CoreKitTests/ClientHeaderTests.swift` | `RodnaPamet/agrent-ios: Tests/NoURLCacheTests.swift` | `3984c0100888` | pattern | Written new |
| `Packages/Tests/CoreKitTests/CompanyPathTests.swift` | `RodnaPamet/agrent-ios: Tests/PathEncodingTests.swift` | `3984c0100888` | pattern | Written new for these paths |
| `Packages/Tests/CoreKitTests/PagedResponseTests.swift` | `RodnaPamet/agrent-ios: Tests/PagedResponseTests.swift` | `3984c0100888` | adapt | Without the journal |
| `Packages/Tests/CoreKitTests/TimeTests.swift` | `RodnaPamet/agrent-ios: Tests/InstantParsingTests.swift` | `3984c0100888` | adapt | Tests of days, clock changes and age are new |
| `Packages/Tests/CoreKitTests/WireDecimalTests.swift` | `RodnaPamet/agrent-ios: Tests/WireDecimalTests.swift` | `3984c0100888` | adapt | Without the display tests; more unreadable texts |
| `Packages/Tests/TestSeamKitTests/FixtureSeamTests.swift` | `RodnaPamet/agrent-ios: Tests/FixtureSeamTests.swift` | `3984c0100888` | pattern | Written new |
| `scripts/guards.py` | `RodnaPamet/agrent-ios: .github/workflows/ci.yml` | `3984c0100888` | adapt | The guards of the workflow as one tested script, widened to packages |
