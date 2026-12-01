# Connect

Call `initialize()` once before using the API, ideally in `main()`. It sets
up the core, the Android notification channel and the iOS VPN profile,
starts tracking the tunnel state (a tunnel that is already running is picked
up automatically), applies the stored settings and, if
`SingBoxSettings.autoConnectOnStart` is enabled, connects to the active
server.

```dart
await SingBox.instance.initialize(const SingBoxOptions(
  logMaxLines: 3000,
  android: SingBoxAndroidOptions(
    notificationTitle: 'My VPN',
    notificationIcon: 'ic_vpn',
    showTrafficInNotification: true,
    stopActionTitle: 'Disconnect',
  ),
  ios: SingBoxIosOptions(profileName: 'My VPN'),
));
```

## Connecting

`connect()` accepts several kinds of input:

| Input | Result |
| --- | --- |
| A share link (`vless://…`) | Parsed and wrapped into a complete config |
| Several links / a base64 subscription | All servers in a `proxy` selector with an automatic `auto` (URL test) member |
| An outbound JSON object | Wrapped into a complete config |
| A JSON array of outbounds | Same as several links |
| A complete sing-box config | Used as is, with your routing rules applied (`applyRules: false` to disable) |

```dart
await singBox.connect(link);
await singBox.connect(jsonEncode({'type': 'trojan', 'tag': 'tr', 'server': 'example.com', 'server_port': 443, 'password': 'p', 'tls': {'enabled': true}}));
await singBox.connect(myFullConfigJson, applyRules: false);

await singBox.switchServer(otherLink); // reloads in place when connected
await singBox.reload();                // reload the running config
await singBox.restart();               // stop + start
await singBox.disconnect();
```

The final configuration is validated by sing-box before the tunnel starts.
To inspect it without connecting use `buildConfig()`, `checkConfig()`,
`validateConfig()` and `formatConfig()`.

### Waiting for the connection

`connect()` completes once the tunnel is **actually connected**. If the core
fails to start (unreachable rule-set, a broken outbound, a revoked
permission, …) it throws a `SingBoxStartException` whose `message` is the
exact sing-box error; if the tunnel is still connecting after `timeout`
(30 s by default) it throws a `SingBoxTimeoutException` and leaves the tunnel
connecting. Pass `waitUntilConnected: false` to return as soon as the start
was requested and follow `watchConnectionState()` instead.

Start and stop requests are executed in order, so rapid toggling always
ends in the state of the last call: a `connect()` that is still waiting when
`disconnect()` or another `connect()` is called throws a
`SingBoxCancelledException` (usually safe to ignore).

`connect()` asks for the VPN permission when needed (pass
`requestPermission: false` to handle it yourself with
`hasVpnPermission()` / `requestVpnPermission()`). On Android 13+ also call
`requestNotificationPermission()` so the VPN notification is visible.

## Status and statistics

```dart
singBox.status;            // cached SingBoxConnectionStatus
singBox.state.startedAt;   // session start
singBox.watchConnectionStatus().listen((status) { … });
singBox.watchConnectionState().listen((state) {
  if (state.error != null) print('Stopped: ${state.error}');
});
singBox.watchConnectionStats().listen((s) {
  print('${s.downloadSpeed} B/s down, ${s.uploadTotal} bytes up, '
      '${s.connectionsOut} connections, session ${s.duration}');
});
await singBox.waitForStatus(SingBoxConnectionStatus.connected);
```

Back to the [README](../../README.md) · [Errors](errors.md)
