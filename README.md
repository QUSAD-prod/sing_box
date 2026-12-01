# sing_box

[![pub package](https://img.shields.io/pub/v/sing_box.svg)](https://pub.dev/packages/sing_box)
[![likes](https://img.shields.io/pub/likes/sing_box)](https://pub.dev/packages/sing_box/score)
[![platform](https://img.shields.io/badge/platform-android%20%7C%20ios-blue)](#platform-support)
[![sing-box](https://img.shields.io/badge/sing--box-1.14.7-informational)](https://github.com/SagerNet/sing-box)
[![license](https://img.shields.io/badge/license-GPL--3.0--or--later-blue)](#license)

A Flutter VPN plugin powered by [sing-box](https://sing-box.sagernet.org), the
universal proxy platform. It runs the official sing-box core (`libbox`) inside
an Android `VpnService` and an iOS Packet Tunnel Network Extension and exposes
everything a VPN client app needs through a typed Dart API.

> **Unofficial.** This plugin is a community project. It is not affiliated
> with, endorsed by or supported by SagerNet or the sing-box project; report
> problems with the plugin [here](https://github.com/QUSAD-prod/sing_box/issues).

```dart
await SingBox.instance.initialize();
await SingBox.instance.connect('vless://…@example.com:443?security=reality&…#My server');
SingBox.instance.watchConnectionStats().listen((s) => print('↓ ${s.downloadSpeed} B/s'));
```

## Protocol support

The bundled core is **sing-box 1.14.7**. [sing-box-lx](#sing-box-lx-core) is a
fork of sing-box 1.14.6 (version 1.14.6-lx.43) with client extras for current Xray and AmneziaWG
servers; it supports everything the standard core supports.

| Protocol / transport | sing-box core ¹ | sing-box-lx core ² |
| --- | --- | --- |
| VLESS — `tcp`, `ws`, `grpc`, `http` / `h2`, `httpupgrade`, `quic`; TLS; REALITY (`pbk` / `sid` / `spx`); Vision flow | ✓ | ✓ |
| VMess | ✓ | ✓ |
| Trojan | ✓ | ✓ |
| Shadowsocks — SIP002, SIP022 (2022 ciphers), legacy, `obfs-local` / `v2ray-plugin` | ✓ | ✓ |
| Hysteria2 — `salamander` obfs, port hopping | ✓ | ✓ |
| Hysteria v1 | ✓ | ✓ |
| TUIC v5 | ✓ | ✓ |
| AnyTLS | ✓ | ✓ |
| SOCKS4 / SOCKS5 | ✓ | ✓ |
| HTTP(S) proxy | ✓ | ✓ |
| WireGuard (endpoint) | ✓ | ✓ |
| VLESS / VMess / Trojan — XHTTP transport (all modes, with REALITY; Xray `extra` converted) | requires lx | ✓ |
| VLESS post-quantum `encryption` (ML-KEM-768) | requires lx | ✓ |
| AmneziaWG 2.0 / 3.x (`wireguard://` parameters, `.conf`) | requires lx | ✓ |
| REALITY hybrid key share | requires lx | ✓ |
| Round-robin `urltest` groups (`mode: round_robin`) | requires lx | ✓ |
| TrustTunnel (`tt://` links) ³ | requires lx | ✓ |
| MASQUE (Cloudflare WARP) ³ | requires lx | ✓ |
| `chain` multi-hop outbound | requires lx | ✓ |
| DNS server groups | requires lx | ✓ |
| Tailscale ⁴ | ✗ | ✗ |
| OpenVPN ⁴ | ✗ | ✗ |
| OpenConnect ⁴ | ✗ | ✗ |
| Naive ⁴ | ✗ | ✗ |

Share links for every standard-core protocol parse and export and pass
`sing-box check`.

¹ Standard-core rows were verified end to end on an Android emulator against
a local sing-box server.
² lx-core rows were verified end to end on the Android emulator against real
Xray-core and sing-box-lx servers, or by the lx CLI: round-robin groups,
`chain` outbounds and DNS server groups are config-checked against the lx CLI;
TrustTunnel links parse and pass the lx CLI check but have no live server test
yet.
³ MASQUE and TrustTunnel have no share-link formats: MASQUE is a JSON outbound
only, TrustTunnel links use the `tt://` deep link.
⁴ Not built into either core by design.

## Platform support

| | Android | iOS | macOS | Windows | Linux |
| --- | --- | --- | --- | --- | --- |
| Status | ✓ | ✓ | in development | in development | in development |
| Minimum version | 7.0 (API 24) | 15.0 | – | – | – |
| VPN mechanism | `VpnService` (foreground service) | Packet Tunnel Network Extension | – | – | – |
| Per-app routing | ✅ | ❌ (requires MDM) | – | – | – |
| Kill switch | System setting (*Block connections without VPN*) | `includeAllNetworks` | – | – | – |
| Auto reconnect | Always-on VPN | VPN On Demand | – | – | – |
| Start on boot | ✅ | via On Demand | – | – | – |
| Quick Settings tile | ✅ (Android 7+, add prompt on 13+) | – | – | – | – |
| Simulator / emulator | Emulator: full support | Simulator: UI only, Network Extensions do not run | – | – | – |

The bundled core is built with `with_gvisor`, `with_quic`, `with_wireguard`,
`with_utls`, `with_clash_api` (Apple adds `with_dhcp` and `with_low_memory`).
Tailscale, naive and other heavy components are not included; see
[Building libbox](#building-libbox-yourself).

## Features

**Protocols and transports** — VLESS (Reality, Vision), VMess, Trojan,
Shadowsocks (incl. 2022 and plugins), Hysteria / Hysteria2, TUIC, WireGuard,
AnyTLS, ShadowTLS, SOCKS, HTTP, SSH and more, with WebSocket, gRPC, HTTP/2,
HTTPUpgrade and QUIC transports, uTLS fingerprints and multiplexing. See the
full [protocol table](#protocol-support).

**Share links and subscriptions** — import `vless://`, `vmess://`, `trojan://`,
`ss://`, `hysteria2://`, `hysteria://`, `tuic://`, `anytls://`,
`wireguard://`, `socks://`, `http://` links and base64, plain, sing-box
JSON, SIP008 and **Clash / mihomo YAML** subscriptions; export profiles back
to links.

**Subscriptions by URL** — download and refresh subscriptions with traffic
used, limit and expiry (`subscription-userinfo`), provider name, update
interval and links; automatic updates of stale subscriptions.

**Config generation** — a complete, validated sing-box 1.14 configuration
(TUN, DNS, routing, URL test groups, cache, clash API) is generated from a
link or outbound - or bring your own full config.

**Connection control** — connect, disconnect, reload in place, instant server
switching without reconnecting, automatic best-server selection (URL test).

**Live data streams** — status with error reasons and session start time,
traffic speed and totals, core logs, outbound groups with latencies, active
connections (close individually), clash mode.

**Routing** — everything through the VPN or **only the listed resources**
(e.g. sites blocked in Russia); proxy, bypass or block apps (Android), domains
and subnets, "only these apps use the VPN", bypass LAN, bypass whole countries
(geoip / geosite rule-sets), ordered **custom rules** (domains, keywords,
regexes, IPs, ports, apps, rule-sets by tag or URL, protocols), QUIC blocking,
BitTorrent directly, ad blocking, custom DNS (UDP, TCP, DoT, DoH, DoQ, DoH3),
IP version: IPv4 and IPv6, IPv4 only or IPv6 only; JSON export / import.

**Reliable rule-sets** — the plugin downloads rule-sets itself (with jsDelivr
mirrors) and the core reads local files, so a blocked or slow rule-set host
never stops the VPN from starting.

**Tests** — latency by HTTP `HEAD` / `GET` through the proxy (also while
disconnected and for UDP protocols), TCP handshake or ICMP, speed test
(download / upload capacity and responsiveness, RFC-style network quality),
STUN NAT type / UDP test.

**Persistence and platform integration** — settings, server profiles and
routing rules are stored natively and applied automatically. Android:
foreground notification with live speed and a Stop button, Quick Settings
tile, start on boot, Always-on VPN support. iOS: VPN On Demand (auto
reconnect) and `includeAllNetworks` kill switch.

**Diagnostics** — typed exceptions with the exact sing-box error message,
observer hooks (with a [Talker](https://pub.dev/packages/talker) adapter).

## Installation

```yaml
dependencies:
  sing_box: ^1.1.0
```

Requires Flutter 3.29 or newer (Dart 3.7+).

The native libraries (~85 MB AAR, ~200 MB XCFramework) are too large for
pub.dev. They are downloaded automatically on the first build from this
repository's [GitHub releases](https://github.com/QUSAD-prod/sing_box/releases)
and verified with SHA-256:

- **Android**: by Gradle, cached in `~/.gradle/caches/sing_box/`.
- **iOS (Swift Package Manager)**: by SwiftPM as a binary target.
- **iOS (CocoaPods)**: by the podspec during `pod install`, cached in
  `~/Library/Caches/sing_box/`.

Offline or custom builds: see [Using your own libbox build](#using-your-own-libbox-build).

<details>
<summary><b>Android setup</b></summary>

Nothing is required for a basic setup: the plugin declares the VPN service,
the foreground service type, and the permissions it needs (`INTERNET`,
`ACCESS_NETWORK_STATE`, `CHANGE_NETWORK_STATE`, `ACCESS_WIFI_STATE`,
`FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SYSTEM_EXEMPTED`,
`POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`).

Recommended:

1. **minSdk 24**: the Flutter default since 3.35. Apps created with older
   Flutter versions set `minSdk = 24` in `android/app/build.gradle(.kts)`.
   Both AGP 9 (built-in Kotlin) and AGP 8 with the Kotlin Android plugin
   1.8.22+ are supported.
2. **Notification icon**: add a monochrome vector drawable, e.g.
   `android/app/src/main/res/drawable/ic_vpn.xml`, and pass
   `SingBoxAndroidOptions(notificationIcon: 'ic_vpn')`.
3. **App size**: libbox is ~60 MB per ABI. Publish an App Bundle
   (`flutter build appbundle`) or split APKs per ABI
   (`flutter build apk --split-per-abi`); you can also drop ABIs you do not
   need with `ndk { abiFilters += listOf("arm64-v8a", "armeabi-v7a") }`.
4. **Per-app routing** (`proxyApps`, `bypassApps`, `blockedApps`): on
   Android 11+ other apps are invisible unless you declare
   `QUERY_ALL_PACKAGES` or list them in `<queries>`; see
   [doc/android.md](https://github.com/QUSAD-prod/sing_box/blob/main/doc/android.md#per-app-routing-and-package-visibility).
5. **Wi-Fi rules**: sing-box rules that match Wi-Fi SSID/BSSID need location
   permissions (`ACCESS_FINE_LOCATION`, and `ACCESS_BACKGROUND_LOCATION` on
   Android 10+), which the plugin intentionally does not declare.

See [doc/android.md](https://github.com/QUSAD-prod/sing_box/blob/main/doc/android.md) for details (Always-on VPN, Quick
Settings tile, ProGuard, offline builds, troubleshooting).

</details>

<details>
<summary><b>iOS setup</b></summary>

A VPN on iOS runs in a separate **Packet Tunnel Network Extension** process,
so the host app needs an extra target. This requires a paid Apple Developer
account (the Network Extension capability is not available to free personal
teams), and VPN tunnels do not run in the iOS Simulator.

1. **Add the extension target** with the plugin's setup tool (run it in your
   app directory; no Ruby or CocoaPods needed):
   ```bash
   flutter build ios --config-only
   dart run sing_box:setup_ios
   ```
   It creates `ios/PacketTunnel/` (a provider that is just
   `class PacketTunnelProvider: SingBoxPacketTunnelProvider {}`, `Info.plist`,
   entitlements), adds the Network Extension and App Group entitlements to
   Runner and embeds the extension *before* Flutter's *Thin Binary* phase (no
   *"Cycle inside Runner"*). The extension gets the plugin's `SingBoxTunnel`
   library through Flutter's Swift package when Flutter links plugins with
   Swift Package Manager (the default since Flutter 3.44: **no Podfile
   needed**), or through `pod 'SingBoxTunnel'` in `ios/Podfile` with
   CocoaPods. Re-running it is safe. Options: `--bundle-id`, `--app-group`,
   `--team`, `--target`, `--project`.
2. **Capabilities**: in the Apple Developer portal enable *Network
   Extensions* and *App Groups* (`group.<app bundle id>` by default) for both
   `<app bundle id>` and `<app bundle id>.PacketTunnel`, or let Xcode's
   automatic signing do it.
3. **Deployment target 15.0**: older Flutter versions create apps for an
   earlier iOS (Flutter 3.29: iOS 12.0); set *Minimum Deployments* of Runner
   to 15.0 (or `IPHONEOS_DEPLOYMENT_TARGET = 15.0` in
   `ios/Runner.xcodeproj/project.pbxproj`).
4. Build as usual (`flutter build ios` / `flutter run`).

The manual steps are described in [doc/ios.md](https://github.com/QUSAD-prod/sing_box/blob/main/doc/ios.md#manual-setup).

The defaults match these conventions (`group.<bundle id>` and
`<bundle id>.PacketTunnel`); otherwise pass them explicitly:

```dart
await SingBox.instance.initialize(const SingBoxOptions(
  ios: SingBoxIosOptions(
    appGroup: 'group.com.example.shared',
    tunnelBundleIdentifier: 'com.example.myapp.VPN',
    profileName: 'My VPN',
  ),
));
```

The example app contains a complete, working setup. See
[doc/ios.md](https://github.com/QUSAD-prod/sing_box/blob/main/doc/ios.md) for the manual setup, how the tunnel works,
troubleshooting and memory notes.

</details>

## Quick start

```dart
import 'package:flutter/material.dart';
import 'package:sing_box/sing_box.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SingBox.instance.initialize(const SingBoxOptions(
    android: SingBoxAndroidOptions(notificationTitle: 'My VPN'),
  ));
  runApp(const MyApp());
}

Future<void> toggleVpn() async {
  final singBox = SingBox.instance;
  if (singBox.status.isActive) {
    await singBox.disconnect();
    return;
  }
  try {
    // A share link, several links, a subscription, an outbound JSON object
    // or a complete sing-box config.
    await singBox.connect('ss://YWVzLTEyOC1nY206cGFzcw@203.0.113.1:8388#Demo');
  } on SingBoxPermissionException {
    // The user declined the VPN permission dialog.
  } on SingBoxConfigException catch (e) {
    // e.message is the exact error reported by sing-box.
  }
}
```

```dart
StreamBuilder<SingBoxConnectionStatus>(
  stream: SingBox.instance.watchConnectionStatus(),
  builder: (context, snapshot) => Text(snapshot.data?.name ?? '…'),
);
```

## Examples

The [`example/`](https://github.com/QUSAD-prod/sing_box/tree/main/example) directory contains a complete, working VPN client
that exercises most of the API:

- **sing-box VPN** page — connect / disconnect, live status with error
  reasons, traffic speed and totals, latency of the current server, network
  quality speed test;
- **Servers** — subscriptions by URL (traffic, expiry, update), share links,
  Clash YAML and JSON imports, server profiles, groups with URL test and
  instant switching;
- **Routing** — IP version, bypass / blocked / proxy-only apps, domains and
  subnets, countries, ad blocking, custom DNS;
- **Logs** and **Tools** — permissions, settings, Always-on VPN, Quick
  Settings tile, clash mode, connections, STUN NAT test, the running config.

```bash
cd example
flutter run
```

See [example/README.md](https://github.com/QUSAD-prod/sing_box/blob/main/example/README.md) for a copy-pasteable quick start
and the test commands.

### Testing your app

`SingBoxPlatform.instance` can be replaced with a fake in unit tests:

```dart
class FakeSingBox extends SingBoxPlatform with MockPlatformInterfaceMixin { … }

setUp(() => SingBoxPlatform.instance = FakeSingBox());
```

See `test/support/fake_platform.dart` in this repository for a complete
in-memory implementation.

## Usage guide

The API is summarized below; each topic has a detailed page in
[doc/topics/](https://github.com/QUSAD-prod/sing_box/tree/main/doc/topics/).

### Connect

`connect()` accepts a share link, several links, an outbound or a complete
sing-box config, validates it with the sing-box core and waits until the
tunnel is connected:

```dart
await singBox.connect(link);
await singBox.connect(jsonEncode({'type': 'trojan', 'tag': 'tr', 'server': 'example.com', 'server_port': 443, 'password': 'p', 'tls': {'enabled': true}}));
await singBox.connect(myFullConfigJson, applyRules: false);

await singBox.switchServer(otherLink); // reloads in place when connected
await singBox.reload();                // reload the running config
await singBox.restart();               // stop + start
await singBox.disconnect();
```

Initialization, permissions, waiting semantics and status / statistics:
[Connect](https://github.com/QUSAD-prod/sing_box/blob/main/doc/topics/connect.md).

### Servers & subscriptions

```dart
final imported = await singBox.importServerConfigs(linksOrSubscriptionBody);
await singBox.setActiveServerConfig(imported.first.id);
await singBox.connectToActiveServer();

final sub = await singBox.addSubscription(
  'https://example.com/sub/token',
  name: 'My provider',
);
print('${sub.serverCount} servers, traffic ${sub.used} / ${sub.total}');

await singBox.connectToServers(await singBox.getServerConfigs()); // instant switching
singBox.watchGroups().listen((groups) { … });                     // URL test groups
```

Server profiles, subscriptions (formats, `subscription-userinfo`, updates)
and groups: [Servers & subscriptions](https://github.com/QUSAD-prod/sing_box/blob/main/doc/topics/servers-subscriptions.md).

### Routing

```dart
await singBox.addAppToBypass('com.bank.app');            // Android: not via VPN
await singBox.addDomainToBypass('example.ru');
await singBox.setRoutingMode(SingBoxRoutingMode.proxyListed);
await singBox.updateRoutingRules((r) => r.copyWith(blockedInCountries: ['ru']));
await singBox.setCustomRules([ … ]);
```

Two modes (everything via the VPN, or only listed resources), app / domain /
subnet lists, countries, custom rules, rule-sets, DNS and IP version:
[Routing](https://github.com/QUSAD-prod/sing_box/blob/main/doc/topics/routing.md).

### Ping & tests

```dart
final ping = await singBox.pingCurrentServer();                 // SingBoxPingResult
singBox.pingServers(servers, concurrency: 8).listen((r) { … });

final speed = await singBox.testSpeed();
await for (final r in singBox.runStunTest()) { … }
```

Latency by HTTP `HEAD` / `GET`, TCP handshake or ICMP (also while
disconnected and for UDP protocols), speed test, network quality and STUN
NAT type: [Ping & tests](https://github.com/QUSAD-prod/sing_box/blob/main/doc/topics/ping-tests.md).

### Settings

```dart
await singBox.saveSettings(const SingBoxSettings(
  autoConnectOnStart: true,
  killSwitch: true,
));
await singBox.updateSetting(SingBoxSettings.keyMemoryLimitMb, 300);
```

Settings, OOM protection, `allowBypass` (Android), generated-config options
(TUN, DNS, clash modes), proxy-only mode and the local / system proxy:
[Settings](https://github.com/QUSAD-prod/sing_box/blob/main/doc/topics/settings.md).

### Errors

Every failure is a `SingBoxException` with a `code` — `SingBoxConfigException`,
`SingBoxPermissionException`, `SingBoxStartException`, … — carrying the exact
sing-box error message. Runtime failures stop the tunnel and are reported in
`SingBoxConnectionState.error`. The full table and the observer hooks
(Talker): [Errors](https://github.com/QUSAD-prod/sing_box/blob/main/doc/topics/errors.md).

### Live data

```dart
singBox.watchClashMode().listen((m) => print('${m.current} of ${m.modes}'));
await singBox.setClashMode('Global'); // Rule / Global / Direct

singBox.watchConnections().listen((list) { … });
await singBox.closeConnection(id);
await singBox.closeAllConnections();

singBox.watchLogBuffer(maxEntries: 1000).listen((entries) { … });
singBox.watchLogs().where((e) => e.level.isAtLeast(SingBoxLogLevel.warn)).listen(print);
await singBox.clearLogs();

singBox.watchNotifications().listen((n) => print(n.title)); // core notifications
```

Crash and OOM-killer reports of the core: `getCoreReports()` (both cores).

## Supported share links

| Scheme | Notes |
| --- | --- |
| `vless://` | TLS / Reality (`pbk`, `sid`, `spx`), Vision flow, `tcp`, `ws`, `grpc`, `http`/`h2`, `httpupgrade`, uTLS `fp`. lx core: `type=xhttp` (`mode`, `extra`), `encryption` |
| `vmess://` | v2rayN base64 JSON, Xray and Shadowrocket formats |
| `trojan://` | TLS, transports as VLESS |
| `ss://` | SIP002, SIP022 (2022 ciphers) and legacy formats, `obfs-local` / `v2ray-plugin` |
| `hysteria2://`, `hy2://` | obfs `salamander`, port hopping, bandwidth |
| `hysteria://` | v1 |
| `tuic://` | v5 |
| `anytls://` | AnyTLS |
| `wireguard://`, `wg://` | WireGuard endpoint. lx core: AmneziaWG `jc`, `jmin`, `jmax`, `s1`-`s4`, `h1`-`h4`, `i1`-`i5`, AWG 3 fields |
| `tt://` | TrustTunnel deep link (DEEP_LINK.md v2), needs the lx core: the first address is the node, `custom_sni`/hostname → `tls.server_name`, the DER chain becomes PEM, HTTP/3 → `quic`; `anti_dpi` and `dns_upstreams` are dropped, `subscription_url` and `client_random` links fail with a clear message |
| `socks://`, `socks5://`, `socks5h://`, `socks4://`, `http://`, `https://` | Plain proxies |

`ssr://` (ShadowsocksR) and mKCP are not supported by sing-box; such links
fail with a `FormatException` that says so. XHTTP (also on `vmess://` and
`trojan://`), VLESS `encryption` and AmneziaWG need the
[sing-box-lx core](#sing-box-lx-core): on the standard core the link fails
with "… requires the sing-box-lx core" and subscriptions skip it.
`SingBoxShareLink.toLink()` writes these features back.

## Supported subscription formats

`SingBoxShareLink.parseSubscription()`, `importServerConfigs()` and
`addSubscription()` detect the format automatically:

| Format | Notes |
| --- | --- |
| Share links | One per line, plain or base64 (standard or URL-safe, also per line) |
| sing-box JSON | A complete configuration (its proxy outbounds and endpoints are taken) or an outbound array |
| SIP008 | Shadowsocks `{"servers": [...]}` |
| Clash / mihomo YAML | The `proxies` list; `proxy-groups`, `rules` and `dns` are ignored |
| WireGuard `.conf` | wg-quick / awg-quick `[Interface]` + `[Peer]` files (also `SingBoxShareLink.parseWireGuardConfig()`); AmneziaWG keys (`Jc`, `S1`-`S4`, `H1 = N-M`, `I1`-`I5`, `HeaderProtectionKey`, …) need the lx core |

Clash / mihomo proxy types and options:

| `type` | Converted options |
| --- | --- |
| `ss` | ciphers incl. 2022, `plugin: obfs` / `v2ray-plugin` (websocket), `udp-over-tcp` |
| `vmess` | `cipher`, `alterId`, `tls`, `servername`, `global-padding`, `authenticated-length`, `packet-encoding` |
| `vless` | `flow: xtls-rprx-vision`, `tls`, `reality-opts`, `packet-encoding`; lx core: `encryption` |
| `trojan` | `sni`, `alpn` |
| `hysteria` | `auth-str`, `obfs`, `up` / `down`, `ports`, receive windows (protocol `udp` only) |
| `hysteria2` | `password`, `ports` + `hop-interval`, `obfs: salamander`, `up` / `down` |
| `tuic` | v5 `uuid` + `password`, `congestion-controller`, `udp-relay-mode`, `reduce-rtt`, `heartbeat-interval` |
| `wireguard` | `ip`, `ipv6`, keys, `reserved`, `mtu`, `peers`; lx core: `amnezia-wg-option` |
| `socks5`, `http` | credentials; `tls` for `http` |
| `anytls` | `password`, idle session options |
| `ssh` | `username`, `password`, `private-key`, `host-key` |

Common options: `network` `ws` (`ws-opts`, early data, `v2ray-http-upgrade`),
`grpc`, `h2`, `http` (HTTP obfuscation); `skip-cert-verify`, `alpn`,
`client-fingerprint` (uTLS), `smux`, `tfo`; lx core: `xhttp` (`xhttp-opts`:
`path`, `host`, `mode`, `headers`, `no-grpc-header`, `x-padding-bytes`,
`sc-*`, `reuse-settings`). Proxies sing-box cannot express are skipped:
`ssr`, `snell`, `mieru`, TUIC v4, mKCP, `shadow-tls` / `restls` plugins and
`dialer-proxy` chains, and on the standard core the lx features above.

## sing-box-lx core

Instead of the official core an app can link
[sing-box-lx](https://github.com/Leadaxe/sing-box-lx), a fork of sing-box 1.14.6 (version 1.14.6-lx.43) with client extras for current Xray and AmneziaWG servers:
the XHTTP transport, AmneziaWG 2.0 / 3.x, MASQUE (Cloudflare WARP),
TrustTunnel, the post-quantum VLESS `encryption` and REALITY key share,
`chain` outbounds, round-robin balancing, DNS server groups and idle-suspend
of WireGuard endpoints. The core is chosen when the app is built, in the
app's `pubspec.yaml`:

```yaml
sing_box:
  core: lx   # standard (default) or lx
```

The environment variable `SING_BOX_CORE` (or the Gradle property
`singBox.core`) overrides it. iOS with Swift Package Manager (the default
since Flutter 3.44) cannot read the app's `pubspec.yaml`: build with
`SING_BOX_CORE=lx flutter build ios` (or start Xcode from a shell with that
variable); CocoaPods builds read the `pubspec.yaml`. After switching the core
on iOS run `flutter clean` and delete `~/Library/Developer/Xcode/DerivedData/
Runner-*`, otherwise Xcode keeps the other core's precompiled module. At runtime `SingBox.instance.core` tells which
core runs and `supports(SingBoxCoreFeature.xhttp)` checks a feature; members
that need the lx core live in `SingBoxExtended.instance` (the same object as
`SingBox.instance`) and throw a `SingBoxUnsupportedException` ("requires the
sing-box-lx core") on the standard core.

Share links, subscriptions and `connect()` follow the linked core:
`SingBoxShareLink.parse()` / `parseSubscription()` / `parseWireGuardConfig()`
take a `core:` (default: the app's core after `initialize()`, the standard
core before it). With the lx core they read XHTTP (Xray's `type=xhttp`,
`mode` and `extra` JSON; its `downloadSettings` is not supported by the fork),
VLESS `encryption` and AmneziaWG (`wireguard://` parameters, `.conf` files,
mihomo `amnezia-wg-option`). With the standard core links with these
features fail, subscriptions skip them, `connect()` throws a
`SingBoxConfigException` for such outbounds and `connectToServers()` leaves
such stored servers out. XHTTP (all modes, with REALITY), VLESS encryption
(ML-KEM-768) and AmneziaWG 2 / 3 links and `.conf` files are tested end to
end through the Android VPN against Xray-core 26.9.9 and sing-box-lx servers.

`SingBoxExtended.connectToServers(strategy:)` chooses how the automatic
group works: `SingBoxGroupStrategy.urlTest` (the default) picks the fastest
profile, `roundRobin` balances the connections over a rotating pool of
profiles (needs the lx core; `SingBoxConfigBuilder.build(groupStrategy:)`
writes `mode: round_robin` into generated configurations).

While the lx tunnel runs, `SingBoxExtended.getPool(groupTag)` shows which
profiles are in the rotation pool with their delays, `getRules()` returns
the route and DNS rules of the running core, and `watchDnsQueries()` a
stream of every DNS resolution (server, records and the process that asked).

Status: the lx libbox is published in the combined release
`libbox-for-1.1.0` (one release with the standard core); to build it
yourself run `scripts/build_libbox.sh android apple --core lx --install`. The plugin's
whole Android end-to-end suite passes on both cores; on iOS the simulator
checks (no tunnel there) pass with both cores, with SwiftPM and CocoaPods. A
running lx tunnel on an iPhone is not tested yet: the Network Extension has
a ~50 MB memory limit and the lx core is ~7 % larger.

## Building libbox yourself

```bash
scripts/build_libbox.sh android apple --install
```

The script fetches the sing-box version from `LIBBOX_VERSION`, installs
SagerNet's `gomobile` and builds `build/libbox/libbox.aar` and
`build/libbox/Libbox.xcframework(.zip)` with SHA-256 files. `--install` copies
them into the plugin so local builds skip the download. Requirements: Go 1.26+,
Android SDK + NDK, JDK 17/21, Xcode. Set `LIBBOX_TAGS` to change the compiled
features. `--core lx` builds the sing-box-lx core (version from
`LIBBOX_LX_VERSION`) into `build/libbox-lx/`; `--install` then puts it at
`android/libs/libbox-lx.aar` and `ios/sing_box/Frameworks/lx/`.

### Using your own libbox build

- Android: set the Gradle property `singBox.libboxAar=/path/to/libbox.aar`
  (in `android/gradle.properties`) or the environment variable
  `SING_BOX_LIBBOX_AAR`.
- iOS: put `Libbox.xcframework` into the plugin's `ios/sing_box/Frameworks/`
  (for a pub dependency: `.symlinks/plugins/sing_box/ios/sing_box/Frameworks/`),
  or point downloads to a mirror with `SING_BOX_LIBBOX_BASE_URL`.

## Troubleshooting

- **Android: VPN starts but there is no traffic** - check the logs
  (`watchLogs()`); most often the server is unreachable or the credentials are
  wrong. `checkConfig()` reports configuration errors with the exact sing-box
  message.
- **Android: the notification is not shown** - request
  `requestNotificationPermission()` on Android 13+.
- **iOS: `requestVpnPermission()` fails** - the Network Extension capability,
  the App Group or the extension bundle id do not match. The Runner and the
  extension must be signed by the same team and share the App Group.
- **iOS: "Cycle inside Runner"** - move *Embed Foundation Extensions* above
  *Thin Binary* in the Runner build phases.
- **iOS: the extension is killed under load** - Network Extensions are limited
  to about 50 MB of memory. The bundled core is built for low memory use;
  avoid huge rule-sets and keep `oomKiller` at `platformDefault` or `enabled`.
- **The first build is slow** - the native library is downloaded once and
  cached.

## Publishing an app that uses sing_box

- **GPL**: the plugin and the sing-box core are GPL-3.0-or-later, so an app
  that ships them is distributed under the GPL as well: publish the app's
  complete corresponding source code under a GPL-compatible license and keep
  the notices (see [License](#license)).
- **Google Play**: apps that use `VpnService` must have VPN as their core
  functionality and fill in the VPN declaration and the foreground service
  declaration (`systemExempted`) in the Play Console. Apps that declare
  `SingBoxProxyService` for the proxy-only mode also describe the
  `specialUse` foreground service there.
- **App Store**: VPN apps must be published by a developer enrolled as an
  organization (App Review Guideline 5.4) and need the Network Extension
  entitlement for both the app and the extension.
- **Size**: ship an App Bundle (Android) - each ABI adds ~60 MB of libbox.

## Migrating from 1.0.0

1.1.0 is backwards compatible: existing apps build and run unchanged,
nothing must be migrated.

- **Changed measurement default**: `SingBoxPingMethod.urlTest` is a
  deprecated alias of `proxyHead`, and `pingServers()` now measures with
  `proxyHead` by default instead of a TCP handshake while the VPN is
  stopped. Pass `method: SingBoxPingMethod.tcp` for the old behaviour.
- **`bypassCountries: ['ru']`** now also connects the sites that only work
  from inside Russia directly (`geosite-ru-available-only-inside`).
- **Deprecated, still working**: `SingBoxSettings.disableMemoryLimit` →
  `oomKiller: SingBoxOomKiller.off`.
- **Lower minimum**: Flutter 3.29+ / Dart 3.7+ (1.0.0 required
  Flutter 3.44+ / Dart 3.12+), so apps may lower their own requirement.
- Everything else is additive: subscriptions, Clash YAML, built-in routing,
  four ping methods, iOS without CocoaPods, engine options, the
  sing-box-lx core with round-robin and observability, TrustTunnel links.

## Migrating from 0.0.1

1.0.0 is a rewrite on top of sing-box 1.14:

- Action methods (`connect`, `disconnect`, …) return `Future<void>` and throw
  `SingBoxException`s instead of returning `false`.
- `watchSingBoxConnectionStatus` / `watchSingBoxConnectionStats` /
  `getActiveSingBoxServerConfig` are deprecated in favour of
  `watchConnectionStatus` / `watchConnectionStats` / `getActiveServerConfig`.
- `SingBoxConnectionStatus` has four values (`disconnected`, `connecting`,
  `connected`, `disconnecting`); the failure reason is in
  `SingBoxConnectionState.error`.
- `SingBoxConnectionStats` uses `uploadSpeed`, `downloadSpeed`,
  `uploadTotal`, `downloadTotal`, `duration` (old names are deprecated getters).
- Routing lists moved from `SingBoxSettings` to `SingBoxRoutingRules`.
  "Blocked" apps/domains are now really blocked; use the bypass lists to
  exclude them from the VPN.
- iOS needs the Packet Tunnel extension target described above.

## Contributing

Bug reports and pull requests are welcome.
[CONTRIBUTING.md](https://github.com/QUSAD-prod/sing_box/blob/main/CONTRIBUTING.md)
describes the development setup and the test suites (unit tests validated
with the real sing-box CLI, Android emulator end-to-end tests, the iOS
simulator smoke test) and
[how releases are made](https://github.com/QUSAD-prod/sing_box/blob/main/doc/releasing.md).

## License

Copyright (C) 2025-2026 QUSAD-prod.

This program is free software: you can redistribute it and/or modify it under
the terms of the GNU General Public License as published by the Free Software
Foundation, either version 3 of the License, or (at your option) any later
version ([LICENSE](https://github.com/QUSAD-prod/sing_box/blob/main/LICENSE)). Versions up to 0.0.1 were released under the MIT
License.

The native code is partly adapted from the official sing-box clients, and the
sing-box core (`libbox`) is GPL-3.0-or-later with an additional naming clause;
see [THIRD_PARTY_NOTICES.md](https://github.com/QUSAD-prod/sing_box/blob/main/THIRD_PARTY_NOTICES.md). "sing-box" is the name of
the SagerNet project; this plugin is not affiliated with it.

## Support

Found a bug or need a feature? Open an issue at
https://github.com/QUSAD-prod/sing_box/issues.

If `sing_box` saves you time, support the development:

[![Boosty](https://img.shields.io/badge/Boosty-qusad.prod-%23F15F2C)](https://boosty.to/qusad.prod)
