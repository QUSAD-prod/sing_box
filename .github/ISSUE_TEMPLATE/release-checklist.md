---
name: Release checklist
about: Manual on-device verification scenarios for a sing_box release
title: 'Release checklist vX.Y.Z'
labels: release
assignees: ''
---

Commit/SHA: `…` · Android device/emulator (API): `…` · iOS device (iOS): `…`

Check every box on the release commit (see `doc/releasing.md`); note failures
in a comment with the logs.

## Android

- [ ] connect / disconnect / switch servers while connected
- [ ] Back and swipe-from-Recents while connected (the VPN survives)
- [ ] Quick Settings tile toggles the VPN
- [ ] Boot start (`startOnBoot`) and auto connect on app start
- [ ] Always-on VPN with *Block connections without VPN* (no Stop action)
- [ ] App update while connected (the VPN survives)
- [ ] proxy-only mode: the `specialUse` service starts without the VPN
      permission, HTTP works through `127.0.0.1:2080`
- [ ] OOM killer (`enabled` + memory limit): the tunnel stays up and
      `getCoreReports()` reports pressure

## iOS

- [ ] connect / disconnect; a failing start shows the core error
- [ ] switching servers while connected (instant reload)
- [ ] On Demand rules: connect on demand, kill switch (`includeAllNetworks`)
- [ ] reboot with On Demand enabled (the tunnel comes back)
- [ ] the lx core in the Network Extension under load (~50 MB memory limit)

## After publishing

- [ ] a fresh app builds: `flutter create vpn_check` +
      `flutter pub add sing_box:^x.y.z` + `flutter build apk --debug`
      (the libbox download from the GitHub release works)
- [ ] https://pub.dev/packages/sing_box: README, CHANGELOG, screenshots and
      the score (160/160 expected)
