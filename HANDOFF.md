# sing_box — project handoff

Last updated: 2026-12-02. Status: **1.0.0, 1.1.0 and 1.1.1 are published on pub.dev**
(publisher `qusad-prod.tech`). CI is green. This document is the single entry point
for anyone (human or agent) continuing the project.

---

## 1. What this is

A Flutter VPN plugin wrapping the **sing-box** core. It runs the core as `libbox`
inside an Android `VpnService` (foreground service) and an iOS Packet Tunnel
Network Extension, and exposes a typed Dart API: connect/disconnect, share links,
subscriptions, routing, ping/speed/STUN tests, live stats/logs, settings.

- Repo: `QUSAD-prod/sing_box` (public). License: GPL-3.0-or-later (+ sing-box naming clause).
- pub.dev: https://pub.dev/packages/sing_box
- Minimum: Flutter 3.29 / Dart 3.7 (`environment: sdk ^3.7.0, flutter >=3.29.0`).
- Dependencies: `plugin_platform_interface`, `yaml` (Clash subscriptions).

### Two cores
- **standard** — official `SagerNet/sing-box`, pinned in `LIBBOX_VERSION` (currently **1.14.7**).
- **lx** — `Leadaxe/sing-box-lx` fork, pinned in `LIBBOX_LX_VERSION` (currently **1.14.6-lx.43**).
  Adds XHTTP, VLESS post-quantum encryption, AmneziaWG 2/3, MASQUE, TrustTunnel,
  `chain` outbounds, round-robin groups, DNS groups, observability. **The fork lags
  upstream**: 1.14.6-lx.43 is based on sing-box 1.14.6, not 1.14.7 — do not claim
  "the same version".
- Core choice is at build time: app `pubspec.yaml` `sing_box: core: lx`, env
  `SING_BOX_CORE=lx`, or Gradle `singBox.core`. iOS SwiftPM cannot read the app
  pubspec → must use `SING_BOX_CORE=lx`. lx-only Dart members live in
  `SingBoxExtended` and throw `SingBoxUnsupportedException` on the standard core.

---

## 2. Repository layout & worktrees

The maintainer works in **git worktrees** under `.claude/worktrees/`, NOT the main
checkout. The main checkout (`/Users/qusadprod/projects/sing_box`) is on `main`.
When pointing at files, always give the full absolute worktree path — the main
checkout's `build/` differs from a worktree's.

```
lib/                      Dart API
  sing_box.dart           public export surface
  src/sing_box.dart       facade / state machine (~3k lines)
  src/sing_box_extended.dart  lx-only members
  src/config/             config builder, link parsers, clash, routing rules, rule-sets
  src/models/             typed models (settings, ping_result, subscription, lx_observability, …)
  src/observer/           observer hooks + Talker adapter
  src/tool/               setup_ios (dart run sing_box:setup_ios), pbxproj editor
android/src/main/kotlin/com/qusadprod/sing_box/
  core/                   LibboxRuntime, CommandSession, Settings
  core-lx/ , core-standard/  per-core command handlers (source-set split)
  service/                SingBoxVpnService, DefaultNetworkMonitor, NativePing, ProbeCore, …
ios/sing_box/
  Package.swift           SwiftPM manifest — libbox binary target pins (lets)
  Sources/sing_box/       plugin + Core/lx, Core/standard
  Sources/SingBoxShared/  shared app/extension code
  Sources/SingBoxTunnel/  Packet Tunnel provider
ios/libbox.rb             CocoaPods resolver (parses Package.swift lets)
scripts/                  build_libbox.sh, release_libbox.sh, verify_libbox_release.sh, flatten_xcframework.sh
example/                  full demo app + integration_test/ (e2e)
doc/                      android.md, ios.md, platform_channel.md, releasing.md(.ru), topics/
.github/workflows/        ci.yml, libbox.yml, publish.yml
.github/actions/prepare-sing-box-clis/  composite action building both CLIs
```

---

## 3. libbox releases (IMPORTANT — read before touching releases)

The native binaries (~85 MB AAR, ~200 MB xcframework) are NOT in the pub package.
They are downloaded at build time from this repo's GitHub releases and verified
against SHA-256 pins.

### Scheme (current)
- **One combined release per plugin version**, tag **`libbox-for-<plugin version>`**
  (e.g. `libbox-for-1.1.1`). The tag follows the PLUGIN version, not the core versions.
- **6 assets**: `libbox.aar`, `Libbox.xcframework.zip`, `libbox-lx.aar`,
  `Libbox-lx.xcframework.zip`, `sing-box-<ver>-src.tar.gz`,
  `sing-box-lx-<ver>-src.tar.gz` (complete corresponding source, GPL; lx includes
  its 4 submodules: wireguard-go, sing-tun, gvisor, utls).
- Pins live in: `android/libbox.properties` (`version/sha256/baseUrl/fileName` +
  `lx.*`), `ios/sing_box/Package.swift` (`libboxVersion/libboxChecksum`,
  `libboxLxVersion/libboxLxChecksum`, `libboxReleaseTag`, `libboxBaseURL`).
  `ios/libbox.rb` and `scripts/verify_libbox_release.sh` read these.
- `scripts/release_libbox.sh` derives the tag from the pubspec version, builds the
  source archives, uploads all 6 assets, and rewrites the pins. `--publish` to
  upload; `--force` to replace different assets (DANGEROUS, see below).

### Consequences of the plugin-version tag scheme
- **Every plugin version bump (even docs-only) requires a matching `libbox-for-<ver>`
  release** and a pin update, because `verify_libbox_release.sh` derives the tag from
  the pubspec version. 1.1.1 (docs patch) re-published the unchanged cores as
  `libbox-for-1.1.1`.

### Hard-won lessons
- **NEVER delete an old libbox release.** Every published plugin version pins its
  SHA-256. Deleting `libbox-v1.14.4` broke published 1.0.0 (404 on download). It was
  restored from sha-matched originals (gradle cache AAR + an old worktree's iOS zip).
  Renaming a release TITLE is safe; changing its TAG or assets is not.
- Builds are **not byte-reproducible** (toolchain drift, zip timestamps). A fresh CI
  build never matches committed checksums. Publish the exact files whose checksums
  you commit. `libbox.yml` only builds for inspection; it never publishes.
- Old separate releases (`libbox-v1.14.4`, `libbox-v1.14.4-lx.25`) used a per-core
  tag scheme; 1.0.0 still uses `libbox-v1.14.4`. Keep them alive.

### Build toolchain (CI pins)
- Go **1.26** (sing-box 1.14.7 `go.mod` requires >= 1.26; `GOTOOLCHAIN=local` makes
  the pin hard). JDK 21 (Temurin). Android NDK **28.2.13676358**. gomobile =
  SagerNet fork **v0.1.13** (latest; works with Go 1.26). Xcode for Apple.
- Build tags: standard `with_gvisor,with_quic,with_wireguard,with_utls,with_clash_api,badlinkname,tfogo_checklinkname0`;
  lx adds `with_xhttp,with_awg,with_lx_command,with_lx_chain,with_lx_idle_suspend,with_trusttunnel`;
  Apple adds `with_dhcp,grpcnotrace` (+ `with_low_memory` not-macos).
- Local Mac toolchain may differ (Java 26 / NDK 30) — core builds go through CI
  (`libbox.yml`, macOS), not locally.

---

## 4. CI/CD

### Workflows
- **ci.yml** — triggers: `pull_request` (with `paths-ignore: **.md, doc/**,
  example/screenshots/**` → docs-only PRs skip CI) and `workflow_dispatch`.
  **No push-to-main trigger** (merging a PR does not re-run CI). Jobs: `dart`
  (format/analyze/test + lx handshakes + publish dry-run), `libbox release`
  (verify), then matrix builds: Android (standard/lx), iOS (spm/cocoapods ×
  standard/lx), `Android e2e (emulator)`, `Minimum Flutter` (android/ios-cocoapods/ios-spm).
  Builds gate on `dart` + `libbox`.
- **libbox.yml** — `workflow_dispatch` only, macOS, builds BOTH cores, uploads an
  artifact (4 binaries + sha256 + updated pins). Never publishes.
- **publish.yml** — on tag `v[0-9]*.[0-9]*.[0-9]*`. Verify job: tag == `v`+pubspec
  version, CHANGELOG has the section, libbox release assets match pins, **the CI of
  the tag's commit must be green** — resolved via `commits/{sha}/pulls` to the PR
  head (works for merge AND squash AND fast-forward; CI runs on PRs, not main).
  Then format/analyze/test/dry-run. Publish job: `environment: pub.dev`, OIDC
  (`id-token: write`), `dart pub publish --force`. Waits up to 30 min for CI.

### Branch protection (rulesets, not classic protection)
- `main-1` (id 28192809): deletion + non-fast-forward protection.
- `main-2` (id 28192810): required status checks = the **12 current CI job names**
  (was stale pre-matrix names that never reported → PRs stuck; fixed 2026-12-01).
  `pull_request` rule. **bypass_actors: RepositoryRole admin (id 5), bypass_mode
  always** → the owner can merge any PR without checks (`gh pr merge N --admin`).
- The `pub.dev` GitHub **environment** (id 29161542878) has required reviewer
  QUSAD-prod (id 71669285). Publish waits for approval; can be approved via
  `gh api -X POST .../actions/runs/{id}/pending_deployments -F environment_ids[]=29161542878 -f state=approved`.

### pub.dev publishing
- Automated publishing from GitHub Actions is enabled on the site (repo
  `QUSAD-prod/sing_box`, tag pattern `v{{version}}`, environment `pub.dev`).
- 1.0.0 was published manually; 1.1.0/1.1.1 via the workflow.

---

## 5. Release procedure (plugin version x.y.z)

1. Branch off main. Bump `pubspec.yaml` `version:`; add `## x.y.z` to CHANGELOG.
2. If cores changed: update `LIBBOX_VERSION`/`LIBBOX_LX_VERSION`, rebuild via
   `libbox.yml` artifact, then `scripts/release_libbox.sh --publish` (creates
   `libbox-for-x.y.z`, rewrites pins). If cores unchanged (docs patch): still run
   `release_libbox.sh --publish` to re-issue `libbox-for-x.y.z` with the staged
   binaries (the scheme requires a matching release).
3. `scripts/verify_libbox_release.sh` must pass.
4. PR → main, merge (owner `--admin` bypass for docs/release patches; CI not required).
5. `git checkout main && git pull && git tag -a vx.y.z -m "sing_box x.y.z" && git push origin vx.y.z`.
6. publish.yml runs → approve the `pub.dev` environment → published.
7. Never delete old libbox releases.

---

## 6. Tests

- **Unit/config** (`flutter test`): ~391 tests. Config tests run `sing-box check` on
  every generated config when `SING_BOX_BIN` / `SING_BOX_LX_BIN` point to CLIs of the
  pinned versions (built by `prepare-sing-box-clis`). Without them, structural
  assertions still run, CLI checks skip.
- **lx handshakes** (`test/config/lx_servers_test.dart`, `E2E_LX_SERVERS=1`): real
  Xray + AmneziaWG servers via `example/integration_test/server/run_e2e_server.sh`
  (needs `SING_BOX_BIN`, `XRAY_BIN`, `SING_BOX_LX_BIN`).
- **Android e2e** (`example/integration_test/`): `vpn_e2e_test.dart` (11),
  `permission_e2e_test.dart` (1), `lx_e2e_test.dart` (12). Orchestrated by
  `.github/scripts/android-e2e.sh` on an API-34 AOSP emulator. Local:
  `SING_BOX_CORE=lx flutter test integration_test/lx_e2e_test.dart -d emulator-5554 --dart-define=E2E_HOST=10.0.2.2`.
- **iOS**: simulator smoke test only (Network Extensions don't run in the simulator).
  A real-device lx tunnel is NOT yet verified (user-dependent; ~50 MB extension limit).
- Native Kotlin unit tests: `./gradlew :sing_box:testDebugUnitTest` (standard core).

---

## 7. Gotchas & lessons (hard-won, do not rediscover)

- **CI AOSP emulator has no Chrome** → per-app e2e uses `com.android.settings`.
- **libbox Android OOM killer measures the whole app process RSS** (`/proc/self/statm`),
  not just the core. A debug Flutter app exceeds small limits; the killer calls
  `ResetNetwork()` mid-connection. e2e memory-monitor test uses 1024 MiB, not 256.
- **`flutter test integration_test` uninstalls the app after each suite** → between
  suites `appops set` hits "No UID"/exit 255 (tolerate it); a fresh install has no VPN
  consent. The permission suite needs the consent-grant loop STOPPED + appops ignore.
- **Default 5 s ping timeout is too short for AmneziaWG** (UDP handshake + probe) on
  the 2-core CI emulator → lx e2e uses `timeout: 15 s`.
- **DNS-stream e2e**: a single `example.com` lookup can be answered from a resolver
  cache → use unique subdomains in a loop until the stream emits.
- **Emulator ColorBuffer / "Failed to bind to texture"** under swiftshader are
  transient noise, not failures.
- **Gradle "Could not find kotlin-stdlib 2.2.21"** on plugins.gradle.org while sibling
  jobs pass → transient; rerun the failed jobs, don't change code.
- **GitHub network from the maintainer Mac was flaky** (TLS timeouts / EOF on
  api/uploads.github.com): watches, downloads and release uploads can die mid-transfer.
  Verify run state before trusting a watch exit code (compound commands mask it).
- **Background GUI processes** (emulator/dev server) the user keeps using: launch via
  the tool's `run_in_background`, not `nohup` in a foreground call (dies on cleanup).
- **macOS screenshot temp paths** are NFD-normalized; Read/image() fail on them — view
  via base64 chunks + a data URL.
- **pub.dev "inflated Dart SDK"** after a release = stale previous-version value shown
  while analysis is pending; the published pubspec is correct. Resolves after analysis.

---

## 8. Pending / future work

- **Semver gray zone** (documented, 1.1.0): `SingBoxPingMethod` ordinals reordered
  (exhaustive user switches break at compile time); ping default changed to
  `proxyHead`; `bypassCountries: ['ru']` adds `geosite-ru-available-only-inside`.
  README "nothing must be migrated" is slightly overstated.
- **Docs gaps**: lx observability (`getPool`/`getRules`/`watchDnsQueries`) missing from
  dartdoc topic pages; `example/README` could cover more.
- **Real-device iOS verification** (esp. lx tunnel under the ~50 MB extension limit).
- **Self-hosted Mac runner**: maintainer is considering registering their Mac as a
  self-hosted runner to replace flaky hosted macOS runners. CAUTION: public repo —
  only use self-hosted for trusted events (workflow_dispatch / push to main), NOT
  fork PRs. Setup: Settings → Actions → Runners; `runs-on: [self-hosted, macOS]`.
- **Release checklist issue** not filed; real-device results unrecorded
  (`.github/ISSUE_TEMPLATE/release-checklist.md`, `doc/releasing.md`).
- `debugPrint` at `lib/src/sing_box.dart:298` (intentional guard for a throwing observer).

---

## 9. Quick reference

```bash
# build both core CLIs locally (Go 1.26)
scripts/build_libbox.sh android apple            # standard
scripts/build_libbox.sh android apple --core lx  # lx
# install local copies (skip download in example builds)
scripts/build_libbox.sh android apple --install
# publish a combined libbox release (derives tag from pubspec version)
scripts/release_libbox.sh --publish
scripts/verify_libbox_release.sh
# run the demo on an emulator
cd example && flutter run -d emulator-5554
# merge a docs/release PR without CI (owner)
gh pr merge N --admin --squash
```

Key paths: pins `android/libbox.properties`, `ios/sing_box/Package.swift`;
release scripts `scripts/`; CI `.github/workflows/`; e2e orchestration
`.github/scripts/android-e2e.sh`; release guide `doc/releasing.md` (+ `.ru`).