# Servers & subscriptions

## Server profiles

```dart
final imported = await singBox.importServerConfigs(linksOrSubscriptionBody);
await singBox.setActiveServerConfig(imported.first.id);
await singBox.connectToActiveServer();

final server = SingBoxServerConfig.fromOutbound(outboundJson, name: 'Office');
await singBox.addServerConfig(server);
await singBox.updateServerConfig(server.copyWith(name: 'Office (new)'));
await singBox.removeServerConfig(server.id);
final all = await singBox.getServerConfigs();

final link = SingBoxShareLink.toLink(server.outbound!); // export
```

## Subscriptions

`addSubscription()` downloads a subscription URL, imports its servers as
profiles (their `subscriptionId` is the subscription id) and stores the
subscription with the metadata the provider sends in its response headers:

```dart
final sub = await singBox.addSubscription(
  'https://example.com/sub/token',
  name: 'My provider',              // optional: else profile-title or the host
  headers: {'x-hwid': deviceId},    // optional extra request headers
);
print('${sub.name}: ${sub.serverCount} servers');
print('traffic ${sub.used} / ${sub.total} bytes, expires ${sub.expire}');

await singBox.updateSubscription(sub.id);               // download again
await singBox.updateSubscriptions(onlyStale: true);     // e.g. on app resume
await singBox.editSubscription(sub.copyWith(updateInterval: const Duration(hours: 6)));
await singBox.removeSubscription(sub.id);               // and its servers

singBox.watchSubscriptions().listen((subs) { … });
```

| `SingBoxSubscription` field | Source |
| --- | --- |
| `upload`, `download`, `total`, `expire` (and `used`, `remaining`, `isExpired`) | `subscription-userinfo` |
| `name` | your `name`, else `profile-title` (plain or `base64:`), else the `content-disposition` file name, else the URL host |
| `providerUpdateInterval` | `profile-update-interval` (hours); `updateInterval` overrides it, default 24 h |
| `webPageUrl`, `supportUrl`, `announce` | `profile-web-page-url`, `support-url`, `announce` |
| `lastUpdated`, `lastError`, `serverCount` | the last update |

* **Formats**: share links (plain or base64), a sing-box configuration or
  outbound list, SIP008 and Clash / mihomo YAML (see
  [Supported subscription formats](../README.md#supported-subscription-formats)).
* **User-Agent**: many providers choose the format by it. The default is
  `sing-box/<core version>`; change it for all subscriptions with
  `SingBox.subscriptionUserAgent` or per subscription with `userAgent`.
* **Updates**: `initialize()` refreshes subscriptions with `autoUpdate`
  that are older than their interval; call `updateSubscriptions(onlyStale:
  true)` again when the app returns to the foreground. An update replaces
  the subscription's servers; servers keep their id
  (`<subscription id>/<server name>`) and `enabled` flag when the provider
  keeps their names, so the active server stays selected. A running tunnel
  is not reloaded.
* **Errors**: a failed download or a body without supported servers throws
  `SingBoxSubscriptionException` (with `statusCode` for HTTP errors); for
  updates it is also stored in `lastError` and the old servers are kept.

## Groups and instant switching

Connect with several servers at once to switch between them without
reconnecting and to let sing-box pick the fastest one:

```dart
await singBox.connectToServers(await singBox.getServerConfigs());

singBox.watchGroups().listen((groups) {
  for (final group in groups) {
    print('${group.tag}: ${group.selected}');
    for (final item in group.items) {
      print('  ${item.tag}: ${item.urlTestDelay ?? '-'} ms');
    }
  }
});

await singBox.selectOutbound(SingBoxConfigBuilder.proxyTag, 'Server B');
await singBox.selectOutbound(SingBoxConfigBuilder.proxyTag, SingBoxConfigBuilder.autoTag);
await singBox.urlTest(SingBoxConfigBuilder.proxyTag);           // test every member
final group = await singBox.testGroup(SingBoxConfigBuilder.proxyTag);
```

With the sing-box-lx core, `SingBoxExtended.connectToServers(strategy:
SingBoxGroupStrategy.roundRobin)` balances the connections over a rotating
pool of profiles; see [sing-box-lx core](../README.md#sing-box-lx-core).

Back to the [README](../../README.md) · [Ping & tests](ping-tests.md)
