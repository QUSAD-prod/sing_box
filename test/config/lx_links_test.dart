import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sing_box/sing_box.dart';

import 'support/sing_box_check.dart';

// Keys made with `sing-box generate wg-keypair` / `reality-keypair`.
const wgPrivate = '4JcQRON3hnnimIL+nnRdM7RvH2HTn2W8+ONIE11GR3c=';
const wgPublic = '6c9zBiDfy3VPmq5jKg+rfn25mf2EwFxdC633HEBjECI=';
const realityPublic = 'eaAhh12DahSmQTkaNirUGavpiw1aemyIq-9YxwUq8h0';
const uuid = 'b831381d-6324-4d53-ad4f-8cda48b30811';

/// Xray `extra` of an XHTTP link (the `splithttpSettings` object).
final xhttpExtra = jsonEncode({
  'xPaddingBytes': {'from': 100, 'to': 1000},
  'noGRPCHeader': true,
  'scMaxEachPostBytes': '500000-1000000',
  'xmux': {'maxConcurrency': '16-32', 'hMaxReusableSecs': '1800-3000'},
  'headers': {'User-Agent': 'Mozilla/5.0'},
  'downloadSettings': {'address': 'cdn.example.com'},
  'unknownKey': 1,
});

final xhttpLink =
    'vless://$uuid@example.com:443?type=xhttp&security=reality'
    '&sni=www.apple.com&fp=chrome&pbk=$realityPublic&sid=0123abcd'
    '&path=%2Fxhttp&host=example.com&mode=stream-one'
    '&extra=${Uri.encodeComponent(xhttpExtra)}#XHTTP';

const encryption = 'mlkem768x25519plus.native.0rtt.$realityPublic';

const awgConf = '''
[Interface]
PrivateKey = $wgPrivate
Address = 10.8.1.7/32
# a comment
DNS = 1.1.1.1
MTU = 1376
Jc = 4
Jmin = 10
Jmax = 50
S1 = 55
S2 = 42
S3 = 40
S4 = 12
H1 = 1
H2 = 2
H3 = 3
H4 = 4
HeaderProtectionKey = $wgPublic
ContentPaddingAddition = 10-100
RekeyAfterTime = 100-120
RandomTrailers = on
DisableCookies = on

[Peer]
PublicKey = $wgPublic
PresharedKey = $wgPrivate
Endpoint = 77.239.123.44:30565
AllowedIPs = 0.0.0.0/0, ::/0
PersistentKeepalive = 25-35
''';

const awg2Conf = '''
[Interface]
PrivateKey = $wgPrivate
Address = 10.0.0.2/32
Jc = 10
Jmin = 50
Jmax = 100
S1 = 20
S2 = 20
H1 = 43613244-384550127
H2 = 826869626-2105069164
H3 = 2124774725-2141151992
H4 = 2144594503-2146278491
I1 = <b 0x000100002112a442><r 12>

[Peer]
PublicKey = $wgPublic
Endpoint = [2001:db8::1]:51821
''';

const plainConf = '''
[Interface]
PrivateKey = $wgPrivate
Address = 10.0.0.2/32, fd00::2/128

[Peer]
PublicKey = $wgPublic
Endpoint = vpn.example.com:51820
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
''';

Matcher throwsRequiresLx(String feature) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    '$feature requires the sing-box-lx core',
  ),
);

Map<String, dynamic> configOf(List<SingBoxOutbound> outbounds) =>
    const SingBoxConfigBuilder().build([for (final o in outbounds) o.json]);

void main() {
  group('XHTTP', () {
    test('VLESS link with mode and Xray extra on the lx core', () async {
      final outbound = SingBoxShareLink.parse(xhttpLink, core: SingBoxCore.lx);
      expect(outbound.json['transport'], {
        'type': 'xhttp',
        'x_padding_bytes': '100-1000',
        'no_grpc_header': true,
        'sc_max_each_post_bytes': '500000-1000000',
        'xmux': {
          'max_concurrency': '16-32',
          'h_max_reusable_secs': '1800-3000',
        },
        'headers': {'User-Agent': 'Mozilla/5.0'},
        'host': 'example.com',
        'path': '/xhttp',
        'mode': 'stream-one',
      });
      expect(outbound.json['tls']['reality']['public_key'], realityPublic);
      await expectSingBoxLxAccepts(configOf([outbound]));
    });

    test('requires the lx core', () {
      expect(
        () => SingBoxShareLink.parse(xhttpLink, core: SingBoxCore.standard),
        throwsRequiresLx('The XHTTP transport'),
      );
      // The default before SingBox.initialize() is the standard core.
      expect(() => SingBoxShareLink.parse(xhttpLink), throwsFormatException);
      expect(SingBoxShareLink.tryParse(xhttpLink), isNull);
    });

    test('minimal link, splithttp alias, Trojan and VMess', () async {
      final minimal = SingBoxShareLink.parse(
        'vless://$uuid@example.com:80?type=splithttp#Min',
        core: SingBoxCore.lx,
      );
      expect(minimal.json['transport'], {'type': 'xhttp'});
      final trojan = SingBoxShareLink.parse(
        'trojan://secret@example.com:443?type=xhttp&sni=example.com'
        '&path=/t&mode=packet-up#T',
        core: SingBoxCore.lx,
      );
      expect(trojan.json['transport'], {
        'type': 'xhttp',
        'path': '/t',
        'mode': 'packet-up',
      });
      final vmessJson = {
        'v': '2',
        'ps': 'VMess XHTTP',
        'add': 'example.com',
        'port': '443',
        'id': uuid,
        'aid': '0',
        'net': 'xhttp',
        'type': 'stream-up',
        'path': '/v',
        'tls': 'tls',
        'sni': 'example.com',
      };
      final vmess = SingBoxShareLink.parse(
        'vmess://${base64.encode(utf8.encode(jsonEncode(vmessJson)))}',
        core: SingBoxCore.lx,
      );
      expect(vmess.json['transport'], {
        'type': 'xhttp',
        'path': '/v',
        'mode': 'stream-up',
      });
      await expectSingBoxLxAccepts(configOf([minimal, trojan, vmess]));
    });

    test('rejects an unknown mode and malformed extra', () {
      expect(
        () => SingBoxShareLink.parse(
          'vless://$uuid@example.com:443?type=xhttp&mode=nope',
          core: SingBoxCore.lx,
        ),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('XHTTP mode'),
          ),
        ),
      );
      expect(
        () => SingBoxShareLink.parse(
          'vless://$uuid@example.com:443?type=xhttp&extra=%7Bnope',
          core: SingBoxCore.lx,
        ),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('extra'),
          ),
        ),
      );
    });
  });

  group('VLESS encryption', () {
    final link =
        'vless://$uuid@example.com:443?type=ws&path=%2Fws&security=tls'
        '&sni=example.com&encryption=${Uri.encodeComponent(encryption)}#PQ';

    test('keeps the case-sensitive key on the lx core', () async {
      final outbound = SingBoxShareLink.parse(link, core: SingBoxCore.lx);
      expect(outbound.json['encryption'], encryption);
      await expectSingBoxLxAccepts(configOf([outbound]));
    });

    test('requires the lx core; none is plain VLESS', () {
      expect(
        () => SingBoxShareLink.parse(link, core: SingBoxCore.standard),
        throwsRequiresLx('VLESS encryption'),
      );
      final plain = SingBoxShareLink.parse(
        'vless://$uuid@example.com:443?encryption=none&security=tls',
      );
      expect(plain.json.containsKey('encryption'), isFalse);
    });
  });

  group('AmneziaWG', () {
    test('wireguard:// link with AWG parameters', () async {
      final link =
          'wireguard://${Uri.encodeComponent(wgPrivate)}@203.0.113.7:51820'
          '?publickey=${Uri.encodeComponent(wgPublic)}&address=10.0.0.2/32'
          '&mtu=1280&jc=4&jmin=40&jmax=70&s1=0&s2=0'
          '&h1=1&h2=2&h3=3&h4=4'
          '&i1=${Uri.encodeComponent('<b 0x000100002112a442><r 12>')}#AWG';
      final outbound = SingBoxShareLink.parse(link, core: SingBoxCore.lx);
      expect(outbound.isEndpoint, isTrue);
      expect(outbound.json, containsPair('jc', 4));
      expect(outbound.json, containsPair('jmax', 70));
      expect(outbound.json.containsKey('s1'), isFalse, reason: '0 = unset');
      expect(outbound.json, containsPair('i1', '<b 0x000100002112a442><r 12>'));
      expect(
        () => SingBoxShareLink.parse(link, core: SingBoxCore.standard),
        throwsRequiresLx('AmneziaWG'),
      );
      await expectSingBoxLxAccepts(configOf([outbound]));
    });

    test('AmneziaWG 3.1 .conf (Amnezia export)', () async {
      expect(SingBoxShareLink.isWireGuardConfig(awgConf), isTrue);
      final endpoint = SingBoxShareLink.parseWireGuardConfig(
        awgConf,
        tag: 'AWG3',
        core: SingBoxCore.lx,
      );
      expect(endpoint.tag, 'AWG3');
      expect(endpoint.json, {
        'type': 'wireguard',
        'tag': 'AWG3',
        'mtu': 1376,
        'address': ['10.8.1.7/32'],
        'private_key': wgPrivate,
        'jc': 4,
        'jmin': 10,
        'jmax': 50,
        's1': 55,
        's2': 42,
        's3': 40,
        's4': 12,
        'h1': 1,
        'h2': 2,
        'h3': 3,
        'h4': 4,
        'header_protection_key': wgPublic,
        'content_padding_addition': '10-100',
        'rekey_after_time': '100-120',
        'random_trailers': true,
        'disable_cookies': true,
        'peers': [
          {
            'address': '77.239.123.44',
            'port': 30565,
            'public_key': wgPublic,
            'pre_shared_key': wgPrivate,
            'allowed_ips': ['0.0.0.0/0', '::/0'],
            'persistent_keepalive_interval': '25-35',
          },
        ],
      });
      await expectSingBoxLxAccepts(configOf([endpoint]));
    });

    test(
      'AmneziaWG 2.0 .conf with ranged headers and an IPv6 endpoint',
      () async {
        final endpoint = SingBoxShareLink.parseWireGuardConfig(
          awg2Conf,
          core: SingBoxCore.lx,
        );
        expect(endpoint.tag, 'wireguard-2001:db8::1-51821');
        expect(endpoint.json['h1'], '43613244-384550127');
        expect(endpoint.json['i1'], '<b 0x000100002112a442><r 12>');
        expect(endpoint.json['peers'][0]['address'], '2001:db8::1');
        await expectSingBoxLxAccepts(configOf([endpoint]));
      },
    );

    test('plain WireGuard .conf works on the standard core', () async {
      final endpoint = SingBoxShareLink.parseWireGuardConfig(plainConf);
      expect(endpoint.json['address'], ['10.0.0.2/32', 'fd00::2/128']);
      expect(endpoint.json['peers'][0]['persistent_keepalive_interval'], 25);
      expect(endpoint.json.keys, isNot(contains('jc')));
      await expectSingBoxAccepts(configOf([endpoint]));
    });

    test('AmneziaWG .conf requires the lx core', () {
      expect(
        () => SingBoxShareLink.parseWireGuardConfig(
          awgConf,
          core: SingBoxCore.standard,
        ),
        throwsRequiresLx('AmneziaWG'),
      );
    });

    test('malformed .conf', () {
      expect(
        () => SingBoxShareLink.parseWireGuardConfig(
          '[Interface]\nAddress = 10.0.0.2/32',
        ),
        throwsFormatException,
      );
      expect(
        () => SingBoxShareLink.parseWireGuardConfig(
          '[Interface]\nPrivateKey = $wgPrivate\nAddress = 10.0.0.2/32\n',
        ),
        throwsFormatException,
      );
    });
  });

  group('subscriptions', () {
    final plainLink = 'vless://$uuid@example.com:443?security=tls#Plain';
    final content = '$plainLink\n$xhttpLink\n';

    test('skip lx entries on the standard core', () {
      final standard = SingBoxShareLink.parseSubscription(
        content,
        core: SingBoxCore.standard,
      );
      expect(standard.map((o) => o.tag), ['Plain']);
      final lx = SingBoxShareLink.parseSubscription(
        content,
        core: SingBoxCore.lx,
      );
      expect(lx.map((o) => o.tag), ['Plain', 'XHTTP']);
    });

    test('JSON outbounds and .conf files', () {
      final json = jsonEncode({
        'outbounds': [
          {
            'type': 'vless',
            'tag': 'json-xhttp',
            'server': 'example.com',
            'server_port': 443,
            'uuid': uuid,
            'transport': {'type': 'xhttp'},
          },
          {
            'type': 'vless',
            'tag': 'json-plain',
            'server': 'example.com',
            'server_port': 443,
            'uuid': uuid,
          },
        ],
      });
      expect(
        SingBoxShareLink.parseSubscription(
          json,
          core: SingBoxCore.standard,
        ).map((o) => o.tag),
        ['json-plain'],
      );
      expect(
        SingBoxShareLink.parseSubscription(json, core: SingBoxCore.lx),
        hasLength(2),
      );
      expect(
        SingBoxShareLink.parseSubscription(awgConf, core: SingBoxCore.lx),
        hasLength(1),
      );
      expect(
        SingBoxShareLink.parseSubscription(awgConf, core: SingBoxCore.standard),
        isEmpty,
      );
      expect(
        SingBoxShareLink.parseSubscription(plainConf).single.type,
        'wireguard',
      );
    });
  });

  test('Clash / mihomo YAML on the lx core', () async {
    const yaml = '''
proxies:
  - name: XHTTP
    type: vless
    server: x.example.com
    port: 443
    uuid: $uuid
    tls: true
    servername: x.example.com
    encryption: $encryption
    network: xhttp
    xhttp-opts:
      path: /x
      host: x.example.com
      mode: packet-up
      no-grpc-header: true
      x-padding-bytes: 100-1000
      reuse-settings:
        max-connections: 4-8
  - name: AWG
    type: wireguard
    server: 203.0.113.9
    port: 51820
    ip: 10.0.0.2/32
    private-key: $wgPrivate
    public-key: $wgPublic
    amnezia-wg-option:
      jc: 4
      jmin: 40
      jmax: 70
      s1: 15
      s2: 20
      h1: 1
      h2: 2
      h3: 3
      h4: 4
''';
    final lx = SingBoxShareLink.parseSubscription(yaml, core: SingBoxCore.lx);
    expect(lx.map((o) => o.tag), ['XHTTP', 'AWG']);
    expect(lx.first.json['encryption'], encryption);
    expect(lx.first.json['transport'], {
      'type': 'xhttp',
      'no_grpc_header': true,
      'x_padding_bytes': '100-1000',
      'xmux': {'max_connections': '4-8'},
      'host': 'x.example.com',
      'path': '/x',
      'mode': 'packet-up',
    });
    expect(lx.last.json, containsPair('jc', 4));
    expect(lx.last.json, containsPair('s1', 15));
    await expectSingBoxLxAccepts(configOf(lx));
    expect(
      SingBoxShareLink.parseSubscription(yaml, core: SingBoxCore.standard),
      isEmpty,
    );
  });

  test('toLink round-trips the lx features', () {
    Map<String, dynamic> withoutTag(Map<String, dynamic> json) =>
        Map.of(json)..remove('tag');
    final outbounds = [
      SingBoxShareLink.parse(xhttpLink, core: SingBoxCore.lx),
      SingBoxShareLink.parse(
        'vless://$uuid@example.com:443?security=tls&sni=example.com'
        '&encryption=${Uri.encodeComponent(encryption)}#PQ',
        core: SingBoxCore.lx,
      ),
      SingBoxShareLink.parse(
        'vmess://${base64.encode(utf8.encode(jsonEncode({'v': '2', 'ps': 'V', 'add': 'example.com', 'port': '443', 'id': uuid, 'aid': '0', 'net': 'xhttp', 'type': 'stream-up', 'path': '/v', 'tls': 'tls', 'sni': 'example.com'})))}',
        core: SingBoxCore.lx,
      ),
      SingBoxShareLink.parseWireGuardConfig(
        awgConf,
        tag: 'AWG3',
        core: SingBoxCore.lx,
      ),
    ];
    for (final outbound in outbounds) {
      final link = SingBoxShareLink.toLink(outbound.json);
      final again = SingBoxShareLink.parse(link, core: SingBoxCore.lx);
      final expected = withoutTag(outbound.json);
      if (outbound.type == 'wireguard') {
        // A link carries one peer and only a numeric keepalive.
        (expected['peers'] as List).first.remove(
          'persistent_keepalive_interval',
        );
      }
      expect(withoutTag(again.json), expected, reason: link);
    }
  });

  test('the standard CLI rejects lx configurations', () async {
    final outbound = SingBoxShareLink.parse(xhttpLink, core: SingBoxCore.lx);
    await expectSingBoxRejects(configOf([outbound]));
  });

  group('round-robin groups', () {
    test('build() writes the lx urltest mode', () async {
      final xhttp =
          SingBoxShareLink.parse(xhttpLink, core: SingBoxCore.lx).json;
      final trojan =
          SingBoxShareLink.parse(
            'trojan://secret@198.51.100.4:443#Trojan',
          ).json;
      final config = const SingBoxConfigBuilder().build([
        xhttp,
        trojan,
      ], groupStrategy: SingBoxGroupStrategy.roundRobin);
      final auto = (config['outbounds'] as List)
          .cast<Map<String, dynamic>>()
          .singleWhere((o) => o['tag'] == SingBoxConfigBuilder.autoTag);
      expect(auto['type'], 'urltest');
      expect(auto['mode'], 'round_robin');
      await expectSingBoxLxAccepts(config);
      await expectSingBoxRejects(config);
    });

    test('urlTest is the default and writes no mode', () {
      final config = const SingBoxConfigBuilder().build([
        SingBoxShareLink.parse('trojan://secret@198.51.100.4:443#A').json,
        SingBoxShareLink.parse('trojan://secret@198.51.100.5:443#B').json,
      ]);
      final auto = (config['outbounds'] as List)
          .cast<Map<String, dynamic>>()
          .singleWhere((o) => o['tag'] == SingBoxConfigBuilder.autoTag);
      expect(auto['type'], 'urltest');
      expect(auto.containsKey('mode'), isFalse);
    });
  });
}
