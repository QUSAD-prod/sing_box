// Runs the sing-box-lx CLI as a client of the lx e2e servers on this host
// (example/integration_test/server/run_e2e_server.sh with XRAY_BIN and
// SING_BOX_LX_BIN): every link goes through the plugin's parser, the config
// builder's outbound JSON and a real tunnel to the probe page.
//
//   SING_BOX_LX_BIN=… E2E_LX_SERVERS=1 flutter test test/config/lx_servers_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sing_box/sing_box.dart';

import '../../example/integration_test/lx_links.dart';
import 'support/sing_box_check.dart';

final enabled =
    singBoxLxBinary != null && Platform.environment['E2E_LX_SERVERS'] == '1';

Future<String> fetchThrough(int port) async {
  final client =
      HttpClient()
        ..connectionTimeout = const Duration(seconds: 10)
        ..findProxy = (_) => 'PROXY 127.0.0.1:$port';
  try {
    final request = await client
        .getUrl(Uri.parse(lxProbeUrl))
        .timeout(const Duration(seconds: 15));
    final response = await request.close().timeout(const Duration(seconds: 15));
    return (await response.transform(utf8.decoder).join()).trim();
  } finally {
    client.close(force: true);
  }
}

void main() {
  var port = 22080;
  for (final MapEntry(key: name, value: source)
      in lxServerLinks('127.0.0.1').entries) {
    test(
      name,
      skip: enabled ? null : 'set SING_BOX_LX_BIN and E2E_LX_SERVERS=1',
      () async {
        final outbound =
            SingBoxShareLink.isWireGuardConfig(source)
                ? SingBoxShareLink.parseWireGuardConfig(
                  source,
                  tag: 'proxy',
                  core: SingBoxCore.lx,
                )
                : SingBoxShareLink.parse(
                  source,
                  tag: 'proxy',
                  core: SingBoxCore.lx,
                );
        final listen = port++;
        final config = {
          'log': {'level': 'warn'},
          'inbounds': [
            {'type': 'mixed', 'listen': '127.0.0.1', 'listen_port': listen},
          ],
          if (outbound.isEndpoint) 'endpoints': [outbound.json],
          'outbounds': [
            if (!outbound.isEndpoint) outbound.json,
            {'type': 'direct', 'tag': 'direct'},
          ],
          'route': {'final': 'proxy'},
        };
        final dir = await Directory.systemTemp.createTemp('lx_client');
        final file = File('${dir.path}/c.json')
          ..writeAsStringSync(jsonEncode(config));
        final process = await Process.start(singBoxLxBinary!, [
          'run',
          '-c',
          file.path,
          '-D',
          dir.path,
        ]);
        final output = StringBuffer();
        process.stdout.transform(utf8.decoder).listen(output.write);
        process.stderr.transform(utf8.decoder).listen(output.write);
        try {
          await Future<void>.delayed(const Duration(seconds: 1));
          expect(
            await fetchThrough(listen),
            'sing-box-e2e-ok',
            reason: '$output',
          );
        } finally {
          process.kill();
          await process.exitCode;
          await dir.delete(recursive: true);
        }
      },
    );
  }
}
