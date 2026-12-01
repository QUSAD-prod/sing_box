# Errors

Every failure is a `SingBoxException` with a `code`:

| Exception | When |
| --- | --- |
| `SingBoxConfigException` | Invalid input or the config was rejected by sing-box (message = sing-box error) |
| `SingBoxPermissionException` | VPN permission / profile not granted |
| `SingBoxStartException` | The tunnel failed to start or stopped before it connected (message = sing-box error) |
| `SingBoxTimeoutException` | `connect()` timed out while the tunnel was still connecting |
| `SingBoxCancelledException` | A waiting `connect()` was superseded by `disconnect()` or another `connect()` |
| `SingBoxServiceNotRunningException` | The operation needs a running tunnel |
| `SingBoxUnsupportedException` | Not available on this platform |
| `SingBoxNotInitializedException` | `initialize()` was not called |
| `SingBoxSubscriptionException` | A subscription could not be downloaded or had no supported servers |

Runtime failures that stop the tunnel are reported in
`SingBoxConnectionState.error`.

## Observer hooks

```dart
class MyObserver extends SingBoxObserver {
  @override
  void error(String message, [Object? error, StackTrace? stackTrace]) =>
      debugPrint('[sing_box] $message: $error');
}

SingBox.instance.setObserver(MyObserver());
// or with Talker:
SingBox.instance.setObserver(SingBoxTalkerObserver(talker));
```

Back to the [README](../../README.md) · [Connect](connect.md)
