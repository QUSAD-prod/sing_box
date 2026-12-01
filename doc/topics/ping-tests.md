# Ping & tests

## Latency (ping)

Four ways to measure a server (`SingBoxPingMethod`):

| Method | What is measured | Works for | Tunnel |
| --- | --- | --- | --- |
| `proxyHead` (default) | `HEAD` of `SingBoxConfigOptions.urlTestUrl` through the server, until the response headers arrive | every protocol, UDP based ones included | through it, or a temporary core while stopped |
| `proxyGet` | the same with `GET` | every protocol | same |
| `tcp` | TCP handshake with the server | TCP based protocols (not Hysteria, TUIC, WireGuard, QUIC transports) | bypasses it |
| `icmp` | one ICMP echo | servers that answer ping | bypasses it |

```dart
final current = await singBox.pingCurrentServer();                    // proxyHead
final viaGet = await singBox.pingOutbound('Server B', method: SingBoxPingMethod.proxyGet);
final servers = await singBox.getServerConfigs();
singBox.pingServers(servers, method: SingBoxPingMethod.tcp, concurrency: 8).listen((r) {
  print('${r.serverId}: ${r.success ? '${r.ping} ms' : r.errorMessage}');
});
```

How it works:

* **Connected**: generated and applied configurations contain probe routes:
  a connection from the app to `198.51.100.1:20000+i`
  (`SingBoxConfigOptions.probeAddress`, an unused TEST-NET address) goes
  through outbound `i` to the host of `urlTestUrl`. The app sends the
  request itself, so no local port is opened. Without probe routes (a
  complete config of your own, or the app excluded from the tunnel)
  sing-box's URL test of the outbound is used. `pingServers()` measures the
  profiles of the running configuration and fails the others; connect with
  `connectToServers()` to measure them all.
* **Stopped**: `pingServers()` starts a temporary core in the app (no TUN,
  inbounds on `127.0.0.1`, at most 64 profiles at a time), measures and
  stops it. This also gives real latency for UDP based protocols.
* **TCP / ICMP** are measured natively outside the tunnel; the server name is
  resolved by the underlying network, not by the tunnel's DNS (FakeIP).
  Android protects the sockets from the VPN; iOS measures in the Packet
  Tunnel extension while the tunnel runs. ICMP numbers on emulators are not
  meaningful (the emulator answers itself).

Results carry `method`, `url` and the HTTP `statusCode` (proxy methods).
`SingBoxPingMethod.urlTest` is a deprecated alias of `proxyHead`.

## Speed and NAT tests

```dart
final result = await singBox.testSpeed();
print('${result.downloadMbps} / ${result.uploadMbps} Mbps');

singBox.runNetworkQualityTest().listen((q) {
  print('${q.phase.name}: ${q.downloadMbps} Mbps, RPM ${q.downloadRpm}');
});

await for (final r in singBox.runStunTest()) {
  print('${r.externalAddress} mapping=${r.natMapping.name}');
}
```

The speed test measures download / upload capacity and responsiveness
(RFC-style network quality); the STUN test reports the external address and
the NAT mapping / UDP behaviour.

Back to the [README](../../README.md) · [Servers & subscriptions](servers-subscriptions.md)
