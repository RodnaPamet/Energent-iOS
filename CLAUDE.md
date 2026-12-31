# CLAUDE.md

**Where things are.** The documents live only in the server repository, `energent-web` (https://github.com/RodnaPamet/energent-web). Nothing is copied here. A sub-phase, gate or front section named in a prompt is read there in `docs/roadmap/` (its `README.md` says which file), an annex in `docs/annexes/`, a decision in `docs/adr/` and `docs/decisions.md`, a word in `docs/vocabulary.md`, the result of an earlier gate in `docs/hardening/`. If that repository is not in the session, add it before you start.

**This repository**
- `Packages/`: all shared code, one local package. `CoreKit` (wire types, paths, headers, language, cache age) and `TestSeamKit` (recorded answers for UI tests, debug builds only) exist. `DesignKit`, `AuthKit`, `CoreKitTesting` and the app target join in the next steps of sub-phase 1.4.
- Direction: `CoreKit` imports no other kit, `DesignKit` may import `CoreKit`, `AuthKit` may import both. A kit names no plant, price or company feature. A symbol is `public` only when the app uses it, otherwise `package` or internal.
- Texts for a person are in String Catalogs, Bulgarian as the source. Read them through `Texts` with the person's `AppLanguage`, never in the phone's language.
- A company path starts at `CompanyPath` and nowhere else. A kept value has a `CacheLifetime`; one older than that is `outOfDate` and never shown as current.
- A file taken from another repository gets a row in `provenance/manifest.json`; then run `python3 scripts/provenance.py render`. An outside package needs a row in `docs/licences/software.json`.

**Commands**
```sh
scripts/check.sh                          # everything CI checks; the package tests need a Mac with Xcode
python3 scripts/guards.py                 # checks of the source tree, on any machine
python3 -m unittest discover -s scripts/tests   # the guards catch what is planted
python3 scripts/provenance.py drift       # copied files that changed at their source
scripts/scan-secrets.sh                   # passwords and keys in the whole Git history (Linux)
```
Without Xcode the package tests do not run, and `check.sh` says so and exits with 3. Never report them as passed on the strength of anything but a run.

Every pull request also runs `.github/workflows/security.yml`: secrets in the whole history, new dependencies with known weaknesses, and CodeQL over Swift, Python and the workflows. Repair a finding; never switch a check off to get past it.

You are building **Energent**, a Bulgarian iPhone app and its server for owners of solar and wind plants. Repositories: `energent-web` (Next.js, TypeScript, Prisma, Postgres, Valkey, BullMQ) and `energent-ios` (SwiftUI, iOS 17, Swift 6). Reference repositories, read only: `agri-saas`, `agrent-ios`, `islestone`, `inflect-compliance`.

**Before you write code**, read this roadmap's sub-phase, `docs/adr/`, the `docs/hardening/` files of earlier phases and the code you will touch. If the task contradicts an ADR, a law note or what you find in the code, stop and say so. Do not guess a legal rule, a price, a file format or a vendor's API: read its source, or ask.

**Rules that always hold**
1. *Tenancy.* Every company-owned table has `companyId`, row-level security that the app role cannot bypass, a `companyId`-leading index and a two-company test. A record of another company is a 404.
2. *Layers.* Route: parse and call. Usecase: rules. Policy: who may. Repository: queries. Each privileged route names its permission literally; a refusal is audited.
3. *Numbers.* Money, prices and energy are exact decimals or integers, never floating point. Units are in the name (`kwh`, `eurPerMwh`). Round only when a document is shown, and test the rounding.
4. *Time.* Store UTC interval starts with their length. Show Europe/Sofia. The exchange day is Central European Time. Test days with 92, 96 and 100 quarter-hours.
5. *Missing is not zero.* Zero and negative prices are real values. A missing value is stored as missing, lowers coverage and is shown.
6. *Status.* A result is an estimate, preliminary or final, and says so. A new input makes a new version; the old one is kept.
7. *Rules as data.* Levies, premiums, caps, thresholds and deadlines are dated rows with an act, a gazette reference and a verification status. None is written in code. An unverified rule is never shown as fact.
8. *Data licences.* Each external series carries its licence and whether it may be shown or passed on. The API refuses what the licence does not allow. Never scrape ibex.bg.
9. *Open source.* Inside our code and images, only licences on the allow-list of Annex C.11; an exception needs an accepted ADR. Never GPL or AGPL, with two exceptions that run unmodified in their own containers: PostGIS and ClamAV. Versions pinned, licence gate green, a `PROVENANCE.md` row for each file ported from another repository.
10. *Read only.* Nothing sends a command to a plant before Phase 11.
11. *Secrets.* Vendor, meter-portal and account credentials are encrypted per company, never logged, never in a URL we control, never on the phone.
12. *Privacy.* No names, addresses, plant locations or contract terms in logs, analytics, crash reports or push text. A push carries an id; the phone may add a label the owner chose. Test fixtures are synthetic.
13. *Messages to others.* Code that writes to a trader, an authority, a vendor or a customer ships switched off. The owner makes the first real send.
14. *Language.* Bulgarian is the default and the fallback in the app, on the server, on signed-out pages, in e-mails, notifications, errors, PDFs and exports. English is a complete second language the user may choose. Write the Bulgarian text first. A missing Bulgarian string fails the build. Use the roadmap's vocabulary. Never say or suggest that a trader cheats or owes money because of a market comparison.
15. *Phone.* Every screen handles loading, empty, stale, offline, refused and error states, works at the largest text size and with VoiceOver, and shows how old its data is. Every request goes through the shared client with its contract version.
16. *Contract between the repositories.* The server's OpenAPI file is the contract. A new or changed route is documented, listed in the route inventory and checked for breaking changes in the same pull request.
17. *Tests.* Ship tests that fail when the behaviour breaks. Do not skip, weaken or delete a failing test; find the cause.
18. *People's work.* Never report a trial, interview, call or measurement on a real phone or plant that you did not perform. Prepare the script and an empty form, and list it as open.
19. *One list of tasks.* Project steps and work orders are both `WorkItem`. Never build a second task, comment or cost table.
20. *Small pull requests.* For a sub-phase of size M or L, first propose how you will split it into pull requests, each of which works and is tested alone. Wait for the answer, build the first one and stop.
21. *Plans.* A feature that only paying customers get adds its row to the plan table of 4.7 and asks `entitlementsOf`, never the plan's name.

**When you finish**, report: what was built, what was not, tests run with their results, facts you could not verify, decisions you made that the owner should confirm, and new follow-up issues. Update the docs that your change made wrong.
