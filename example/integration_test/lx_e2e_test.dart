// End-to-end test of the sing-box-lx features through the VPN of an example
// app built with the lx core (`SING_BOX_CORE=lx`). Start the servers with
// `SING_BOX_BIN=… XRAY_BIN=… SING_BOX_LX_BIN=… integration_test/server/run_e2e_server.sh`
// and keep `integration_test/server/grant_vpn_consent.sh` running:
//
//   SING_BOX_CORE=lx flutter test integration_test/lx_e2e_test.dart --dart-define=E2E_HOST=10.0.2.2
import 'dart:convert';
import 'dart:io';
import 'dart:math' show min;

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sing_box/sing_box.dart';

import 'lx_links.dart';

const host = String.fromEnvironment('E2E_HOST', defaultValue: '10.0.2.2');

final singBox = SingBox.instance;

Future<String> fetchProbe({
  Duration timeout = const Duration(seconds: 10),
}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final request = await client.getUrl(Uri.parse(lxProbeUrl)).timeout(timeout);
    final response = await request.close().timeout(timeout);
    return (await response.transform(utf8.decoder).join()).trim();
  } finally {
    client.close(force: true);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await singBox.initialize();
    for (var i = 0; i < 30 && !await singBox.hasVpnPermission(); i++) {
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    singBox.configOptions = const SingBoxConfigOptions(
      urlTestUrl: lxProbeUrl,
      logLevel: SingBoxConfigLogLevel.debug,
    );
  });

  tearDownAll(() async {
    if (singBox.status != SingBoxConnectionStatus.disconnected) {
      await singBox.disconnect();
    }
  });

  testWidgets('the app links the lx core', (tester) async {
    expect(singBox.core, SingBoxCore.lx);
    expect(await singBox.getSingBoxVersion(), contains('-lx.'));
  });

  for (final MapEntry(key: name, value: link) in lxServerLinks(host).entries) {
    testWidgets('$name through the tunnel', (tester) async {
      // Links and `.conf` files go through the same connect() input path.
      await singBox.connect(link);
      expect(singBox.isConnected, isTrue);
      expect(await fetchProbe(), 'sing-box-e2e-ok');
      // The CI emulator is slow; a UDP handshake plus the probe can exceed
      // the default 5 s ping timeout.
      final ping = await singBox.pingCurrentServer(
        timeout: const Duration(seconds: 15),
      );
      expect(ping.success, isTrue, reason: '$ping');
      await singBox.disconnect();
      await singBox.waitForStatus(SingBoxConnectionStatus.disconnected);
    });
  }

  testWidgets('a subscription with every lx server', (tester) async {
    final links = lxServerLinks(host).values.where((l) => l.contains('://'));
    final servers = await singBox.importServerConfigs(links.join('\n'));
    expect(servers, hasLength(links.length));
    await singBox.connectToServers(servers);
    expect(await fetchProbe(), 'sing-box-e2e-ok');
    final results =
        await singBox
            .pingServers(servers, timeout: const Duration(seconds: 15))
            .toList();
    for (final result in results) {
      expect(result.success, isTrue, reason: '$result');
    }
    await singBox.disconnect();
    await singBox.waitForStatus(SingBoxConnectionStatus.disconnected);
    for (final server in servers) {
      await singBox.removeServerConfig(server.id);
    }
  });

  testWidgets('round-robin rotates the pool of several servers', (
    tester,
  ) async {
    final links =
        lxServerLinks(host).values.where((l) => l.contains('://')).toList();
    final servers = await singBox.importServerConfigs(links.join('\n'));
    try {
      await SingBoxExtended.instance.connectToServers(
        servers,
        strategy: SingBoxGroupStrategy.roundRobin,
      );
      expect(singBox.isConnected, isTrue);
      final pool = await SingBoxExtended.instance.getPool(
        SingBoxConfigBuilder.autoTag,
      );
      final names = servers.map((s) => s.name).toSet();
      expect(pool, isNotEmpty);
      expect(pool, hasLength(min(3, servers.length)));
      for (final slot in pool) {
        expect(names, contains(slot.tag), reason: '$slot');
        expect(slot.delay, greaterThanOrEqualTo(0));
      }
      // A few fetches through the rotating pool still reach the probe page.
      for (var i = 0; i < 3; i++) {
        expect(await fetchProbe(), 'sing-box-e2e-ok');
      }
    } finally {
      await singBox.disconnect();
      await singBox.waitForStatus(SingBoxConnectionStatus.disconnected);
      for (final server in servers) {
        await singBox.removeServerConfig(server.id);
      }
    }
  });

  testWidgets('the observability queries work on the lx core', (tester) async {
    await singBox.connect(lxServerLinks(host).values.first);
    expect(singBox.isConnected, isTrue);
    final rules = await SingBoxExtended.instance.getRules();
    expect(rules, isNotEmpty);
    expect(rules.any((r) => r.isDns), isTrue, reason: 'no DNS rules?');
    expect(rules.any((r) => !r.isDns), isTrue, reason: 'no route rules?');
    final pool = await SingBoxExtended.instance.getPool(
      SingBoxConfigBuilder.autoTag,
    );
    // A single outbound has no urltest group: an empty pool, not an error.
    expect(pool, isEmpty);
    await singBox.disconnect();
    await singBox.waitForStatus(SingBoxConnectionStatus.disconnected);
  });

  testWidgets('the DNS query stream emits while connected', (tester) async {
    final firstQuery = SingBoxExtended.instance.watchDnsQueries().first.timeout(
      const Duration(seconds: 30),
    );
    var settled = false;
    firstQuery.then(
      (_) => settled = true,
      onError: (Object _) => settled = true,
    );
    await singBox.connect(lxServerLinks(host).values.first);
    expect(singBox.isConnected, isTrue);
    // Unique subdomains: no resolver cache can answer them, so every lookup
    // reaches the core's hijacked DNS (the probe URL itself is an IP literal -
    // no DNS there). Keep looking up until the stream emits: the command
    // subscription may attach a moment after connect.
    for (var i = 0; i < 30 && !settled; i++) {
      try {
        await InternetAddress.lookup('e2e-$i.example.com');
      } on SocketException {
        // NXDOMAIN is fine: the query is still recorded by the core.
      }
    }
    final query = await firstQuery;
    expect(query.domain, isNotEmpty);
    await singBox.disconnect();
    await singBox.waitForStatus(SingBoxConnectionStatus.disconnected);
  });
}
