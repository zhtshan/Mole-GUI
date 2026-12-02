# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

# Burrow (Mole-GUI): agent instructions

Burrow is a native SwiftUI macOS app that gives a premium GUI to the Mole cleaner CLI
(github.com/tw93/Mole, GPL-3.0). Repo: github.com/zhtshan/Mole-GUI, public, GPL-3.0, a fork of
github.com/khan-umirzakoff/Mole-GUI; releases and updates come from this fork.
Everything about this project is written here or in this repository, never in other projects'
folders or memories.

## Shape
- `Sources/Burrow/Engine`: how Mole is run. `Mole.swift` (pipes: JSON and dry-run text, process
  tracking), `MoleSession.swift` (pseudo-terminal for real actions: Mole keeps its prompts, sudo and
  safety checks; the app answers prompts natively), `Reports.swift` (parsers), `TerminalText.swift`.
- `Sources/Burrow/Design`: the design system (glow cards, dot-matrix numerals, gauges, motion).
- `Sources/Burrow/Features`: one file per page; long-lived scans and stores live in `AppModel`.
  Not pages: `Tray.swift` (menu bar card, live status only while open), `RemovalWatcher.swift`
  (notices an app deleted anywhere, offers its leftovers via the same scan as `Leftovers.swift`),
  `RunSheet.swift`, `Shared.swift`.
- `Sources/Burrow/Tour.swift`: the `-tour <folder>` walk used by `scripts/demo-video.sh`; it only
  navigates and replays a recorded run, never starts a Mole action or scan.
- `Vendor/mole`: the bundled Mole engine (`VERSION` file). Do not edit it; update it as a whole with
  `scripts/update-mole.sh` (newest plain `V1.2.3` release of tw93/Mole: `bin/`, `lib/`, `mole`,
  `LICENSE` from the tag, `analyze`/`status` binaries checked against `SHA256SUMS`: arm64 as
  `bin/*-go`, Intel as `bin/*-go-x86_64`; prints the new version, or nothing when current).
- `scripts/bundle.sh [arm64|x86_64|universal] [dir]` builds `build/Burrow.app` (default arm64: release
  binary + Mole + icon, ad-hoc signed); it keeps the matching Go binaries (lipo for universal) and sets
  the architecture's `SUFeedURL`. `scripts/release-build.sh` builds all three into `build/release`.

## Build rules
- Xcode Command Line Tools only, no Xcode: `swift build`, `swift test`, `scripts/bundle.sh`.
- The `@State` macro plugin ships only with Xcode, so use `@ViewState` (a typealias for
  `SwiftUI.State`) everywhere. Tests use Swift Testing (`import Testing`), not XCTest.
- Tests live in `Tests/BurrowTests/ParserTests.swift`. One test: append `--filter <testName>` to the
  `swift test` command below. Slow tests (real `mo uninstall --dry-run`) run only with
  `BURROW_SLOW_TESTS=1`.
- No new package dependencies without a recorded reason.

## Safety (this runs on the owner's real Mac)
- Agents never run a real Mole action while testing: no `clean`, `uninstall`, `purge`, `slim`,
  `optimize`, `installer` without `--dry-run`, no `touchid enable/disable`, `remove`, `update`.
- In the running app, never press Clean now, Optimize, Uninstall, Remove selected, Move to Trash,
  Slim apps, Touch ID Turn on/off or Remove…, and never confirm a Mole prompt.
- Never write the owner's Mole config and state (`~/.config/mole`, `~/.cache/mole`,
  `~/Library/Logs/mole`); tests use a temporary directory.
- Quit Burrow after testing and make sure no `Burrow.app/Contents/Resources/mole` process remains.

## Screenshots for reviews
`build/Burrow.app/Contents/MacOS/Burrow -startPage <page> -snapshot <file.png> [-snapshotDelay 12]
[-snapshotSize 1080x700]` draws the window offscreen and quits; it works while the screen is locked.
Pages: overview, clean, uninstall, optimize, analyze, projects, installers, slim, history, settings.
`swift test` must run outside the sandbox; after a sandboxed run, `rm -rf .build` first. Since the
macOS 27.2 Command Line Tools the Testing macro plugin is not found by default: run
`swift test -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing`.

## Design bar
Dark, premium, few large elements: squircle cards lit by one hue (rim or inner glow), dot-matrix
numerals, dotted meters, capsule buttons, white circular icon buttons; smooth, purposeful motion that
honours Reduce Motion. Reviews of UI, UX, visuals and motion are done by a Claude `"opus"` critic with
screenshots of every page and the diff, never by Codex (no design taste); Codex only reviews
engine/backend code.

## Releases
Burrow's version is Mole's version (`VERSION` equals `Vendor/mole/VERSION`), released when Mole has a
new one; a release of Burrow's own changes between Mole versions is `<Mole version>.<n>` (`1.75.0.1`,
`1.75.0.2`, …; Sparkle's comparator was checked: 1.75.0 → 1.75.0.1 → 1.76.0 all update, `1.75.0-1`
would not). GitHub releases carry, for each of arm64, x86_64 and universal,
`Burrow-<arch>.dmg`, `Burrow-<arch>.zip` and its appcast (`appcast.xml` for arm64,
`appcast-x86_64.xml`, `appcast-universal.xml`), all from `scripts/release-build.sh`; the notes are Mole's Chinese changelog (`scripts/mole-notes.sh <version>`).
- Automatic: `.github/workflows/mole-update.yml` runs at 00, 08 and 16 UTC (and by hand). A Linux job
  runs `scripts/update-mole.sh`; only on a new Mole does a `macos-26-intel` job vendor it, set
  `VERSION`, `swift test --skip SessionTests` (they need Steam), build (`release-build.sh`; arm64 is
  cross-compiled), commit `Burrow <v>: Mole <v>` to `main` and `gh release create`. arm64 runners
  kept timing out in the queue, hence Intel. CI's Xcode 26 Swift is older than the local 6.4
  toolchain and rejects code it accepts (an ambiguous `Task {}`): after Swift changes, push and run
  `gh workflow run ci.yml` (`.github/workflows/ci.yml`: `swift test` on the same runner, no commit
  or release); mole-update.yml builds nothing when Mole is current. Do not push to `main` while
  mole-update runs, or its own push fails and no release is made.
- To release Burrow's own changes (UI and so on) without a new Mole: `gh workflow run mole-update.yml
  -f gui_release=true`. It takes the next free `<Mole version>.<n>`, tests, builds, commits
  `Burrow <version>` and releases with the commits since the latest release as notes. A new Mole found
  in the same run wins and makes a normal Mole release.
- By hand: set `VERSION`, `scripts/release-build.sh`, then `gh release create v<version>
  build/release/*.dmg build/release/*.zip build/release/*.xml --title "Burrow (Mole-GUI) <version>" --notes-file <notes>`. Never a draft or pre-release: `releases/latest` skips them.

Every installed Burrow reads `github.com/zhtshan/Mole-GUI/releases/latest/download/<its appcast>`
(arm64 and every copy from before the split: `appcast.xml`; Sparkle 2, a binary target in Package.swift; the package itself clones Sparkle's whole history),
downloads in the background and installs on quit, so a release missing an appcast stalls
those users on the old version. The zip is signed with an EdDSA key: locally from the login Keychain, in CI
from the `SPARKLE_ED_KEY` repository secret (`generate_keys -x` export); the public key is
`SUPublicEDKey` in `scripts/bundle.sh`. Never run `generate_keys` again or change that key: installed
copies would reject every later update. Lose the private key and updates stop: keep an export off
this Mac. The owner's global gitignore ignores `*.yml`, so add workflow files with `git add -f`.
Apps are signed with the self-signed "Burrow Self-Signed" code signing certificate (`scripts/sign-identity.sh`; ad-hoc when no keychain has it, but `release-build.sh` refuses): macOS keeps granted permissions only while the designated requirement (`certificate leaf`) stays the same, and ad-hoc pins the code hash. CI imports it from the `SIGN_P12` (base64 .p12) and `SIGN_P12_PASSWORD` secrets. Never replace that certificate, and keep its .p12 off this Mac like the Sparkle key.
Test an update end to end with a copy that has another bundle id and a local http appcast
(`NSAllowsLocalNetworking`), never with the owner's own defaults.

`scripts/demo-video.sh` records the full tour (`build/demo.mp4`, a release asset, plus
`build/demo-raw.mov`): the `-tour` walk, screen-recorded with `screencapture -v` (`cacheDisplay`
misses SwiftUI transitions); the window must stay uncovered ~45 s. `promo/` is the 17 s HyperFrames
edit of that raw take: copy it to `promo/assets/screen.mov`, check the cut times in `index.html`, then
`npx hyperframes@0.8.214 render promo -o build/promo.mp4` (and `-c gif.html` for the README GIF,
`docs/demo.gif`: 880 px, 10 fps, Bayer dither, about 6 MB so it loads fast).

## Performance
Nothing may animate forever behind the content: a repeating animation inside a large layer makes
SwiftUI redraw that layer every frame (v0.2.0 idled at 20–40% CPU from a drifting background).
Check idle CPU with `top -pid` after visual changes. Scan results live in `ResultCache`
(`~/Library/Caches/uz.khan.burrow`); pages never re-scan on appear.
