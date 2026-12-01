# Settings

```dart
await singBox.saveSettings(const SingBoxSettings(
  autoConnectOnStart: true,          // connect to the active server on app start
  autoReconnectOnDisconnect: true,   // iOS: VPN On Demand
  killSwitch: true,                  // iOS: includeAllNetworks
  startOnBoot: true,                 // Android
  quickSettingsTile: true,           // Android
  allowBypass: false,                // Android: apps may bind to another network and leave the VPN
));
await singBox.updateSetting(SingBoxSettings.keyKillSwitch, false);
await singBox.openVpnSettings();     // Android: Always-on VPN / Block connections without VPN
await singBox.requestAddQuickSettingsTile(); // Android 13+
```

## Memory limit (OOM killer)

sing-box can watch its own memory and reset the network (close connections
and free memory) before the system kills it. `oomKiller` and `memoryLimitMb`
are applied when the tunnel starts - reconnect after changing them:

```dart
await singBox.updateSetting(
  SingBoxSettings.keyOomKiller,
  SingBoxOomKiller.reportOnly, // only write out-of-memory reports
);
await singBox.updateSetting(SingBoxSettings.keyMemoryLimitMb, 300);
```

| `SingBoxOomKiller` | Behaviour |
| --- | --- |
| `platformDefault` | iOS: `enabled` (the Network Extension is killed above ~50 MB). Android: `off`, like sing-box-for-android |
| `off` | No monitoring, no Go memory limit |
| `reportOnly` | Monitors and writes reports (`getCoreReports()`), never closes connections |
| `enabled` | Monitors, resets the network at the limit and writes reports |

`memoryLimitMb` (`0` = default) sets the limit; the Go garbage collector
targets 80 % of it. Android without a limit reacts to low available system
memory. iOS: the monitor of the extension always uses the system limit
(50 MB), a different value only moves the garbage collector target.

## Configuration options

`SingBox.configOptions` controls generated configs:

```dart
SingBox.instance.configOptions = const SingBoxConfigOptions(
  logLevel: SingBoxConfigLogLevel.warn,
  tun: SingBoxTunOptions(mtu: 9000, stack: SingBoxTunStack.mixed, enableIpv6: true),
  dns: SingBoxDnsOptions(remote: 'https://1.1.1.1/dns-query', strategy: SingBoxDnsStrategy.preferIpv4),
  urlTestInterval: Duration(minutes: 3),
  enableClashModes: true,
);
```

### Proxy-only mode (Android)

`inboundMode: SingBoxInboundMode.proxyOnly` generates a configuration without
a TUN: no VPN and no VPN permission, only the local proxy (`localProxy`,
default `127.0.0.1:2080`) that apps use through their proxy settings. The app
declares the `specialUse` foreground service for it - see
[doc/android.md](../android.md#proxy-only-mode-no-vpn). iOS cannot run the
core without the VPN and throws `SingBoxUnsupportedException`.

```dart
SingBox.instance.configOptions = const SingBoxConfigOptions(
  inboundMode: SingBoxInboundMode.proxyOnly,
  localProxy: SingBoxLocalProxy(port: 2080),
);
await singBox.connectToActiveServer(); // no VPN permission dialog
```

### Local proxy and system proxy

`localProxy` adds a local HTTP + SOCKS5 proxy (sing-box `mixed` inbound) next
to the TUN; with `systemProxy: true` the VPN also announces it as the system
HTTP proxy (Android 10+, iOS). Apps that honour the system proxy (browsers,
most HTTP clients) then reach it directly instead of through the TUN, which
saves a round of packet processing; all other traffic still uses the TUN.

```dart
SingBox.instance.configOptions = const SingBoxConfigOptions(
  localProxy: SingBoxLocalProxy(
    port: 2080,                   // 127.0.0.1:2080, HTTP and SOCKS5
    systemProxy: true,            // TUN platform.http_proxy
    bypassDomains: ['example.com'],
  ),
);

// While connected: the "System proxy" switch of the official clients.
final status = await singBox.getSystemProxyStatus(); // available / enabled
await singBox.setSystemProxyEnabled(false); // remembered on the device
```

The proxy has no authentication, so every app on the device can use it while
the VPN runs. Android applies `setSystemProxyEnabled()` by reloading the
tunnel; iOS updates the tunnel's network settings in place.

Use `SingBoxConfigBuilder` directly to generate configs without connecting:

```dart
final builder = SingBoxConfigBuilder(options);
final config = builder.build([SingBoxShareLink.parse(link).json], rules: rules);
final patched = builder.apply(userConfig, rules: rules);
```

Back to the [README](../../README.md)
