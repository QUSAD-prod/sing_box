import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sing_box/sing_box.dart';

import 'support/sing_box_check.dart';

/// A self-signed P-256 certificate for `vpn.example.com` (DER), generated
/// for these tests: the `tt://` link carries the chain as DER and sing-box
/// parses the converted PEM.
const ttCertificateDer = <int>[
  48,
  130,
  1,
  103,
  48,
  130,
  1,
  14,
  160,
  3,
  2,
  1,
  2,
  2,
  20,
  86,
  100,
  21,
  166,
  143,
  127,
  188,
  89,
  190,
  118,
  146,
  253,
  154,
  27,
  6,
  79,
  173,
  77,
  108,
  237,
  48,
  10,
  6,
  8,
  42,
  134,
  72,
  206,
  61,
  4,
  3,
  2,
  48,
  26,
  49,
  24,
  48,
  22,
  6,
  3,
  85,
  4,
  3,
  12,
  15,
  118,
  112,
  110,
  46,
  101,
  120,
  97,
  109,
  112,
  108,
  101,
  46,
  99,
  111,
  109,
  48,
  30,
  23,
  13,
  50,
  54,
  49,
  49,
  50,
  54,
  49,
  55,
  51,
  55,
  53,
  52,
  90,
  23,
  13,
  51,
  54,
  49,
  49,
  50,
  51,
  49,
  55,
  51,
  55,
  53,
  52,
  90,
  48,
  26,
  49,
  24,
  48,
  22,
  6,
  3,
  85,
  4,
  3,
  12,
  15,
  118,
  112,
  110,
  46,
  101,
  120,
  97,
  109,
  112,
  108,
  101,
  46,
  99,
  111,
  109,
  48,
  89,
  48,
  19,
  6,
  7,
  42,
  134,
  72,
  206,
  61,
  2,
  1,
  6,
  8,
  42,
  134,
  72,
  206,
  61,
  3,
  1,
  7,
  3,
  66,
  0,
  4,
  222,
  133,
  193,
  211,
  227,
  18,
  87,
  173,
  186,
  83,
  251,
  110,
  195,
  39,
  78,
  104,
  205,
  185,
  47,
  104,
  49,
  162,
  13,
  48,
  238,
  147,
  67,
  123,
  59,
  18,
  40,
  88,
  171,
  222,
  73,
  57,
  34,
  136,
  25,
  107,
  118,
  226,
  229,
  100,
  52,
  47,
  66,
  127,
  47,
  52,
  145,
  83,
  97,
  223,
  84,
  219,
  249,
  133,
  82,
  85,
  103,
  80,
  63,
  236,
  163,
  50,
  48,
  48,
  48,
  29,
  6,
  3,
  85,
  29,
  14,
  4,
  22,
  4,
  20,
  119,
  236,
  107,
  194,
  161,
  141,
  104,
  194,
  73,
  148,
  226,
  172,
  241,
  205,
  30,
  196,
  158,
  53,
  51,
  120,
  48,
  15,
  6,
  3,
  85,
  29,
  19,
  1,
  1,
  255,
  4,
  5,
  48,
  3,
  1,
  1,
  255,
  48,
  10,
  6,
  8,
  42,
  134,
  72,
  206,
  61,
  4,
  3,
  2,
  3,
  71,
  0,
  48,
  68,
  2,
  32,
  51,
  166,
  8,
  214,
  154,
  192,
  86,
  89,
  231,
  21,
  56,
  244,
  231,
  204,
  17,
  191,
  47,
  227,
  211,
  230,
  74,
  84,
  176,
  146,
  10,
  65,
  168,
  217,
  130,
  45,
  250,
  204,
  2,
  32,
  30,
  102,
  21,
  49,
  89,
  35,
  249,
  173,
  255,
  8,
  52,
  216,
  76,
  84,
  182,
  18,
  31,
  142,
  48,
  60,
  245,
  248,
  44,
  110,
  45,
  248,
  130,
  45,
  102,
  167,
  0,
  252,
];

// ---------------------------------------------------------------------------
// A minimal encoder of the TrustTunnel DEEP_LINK.md v2 payload, used to
// build test links.
// ---------------------------------------------------------------------------

List<int> _varint(int value) {
  if (value < 64) return [value];
  if (value < 16384) return [0x40 | (value >> 8), value & 0xFF];
  if (value < 1 << 30) {
    return [
      0x80 | (value >> 24),
      (value >> 16) & 0xFF,
      (value >> 8) & 0xFF,
      value & 0xFF,
    ];
  }
  return [
    0xC0 | ((value >> 56) & 0x3F),
    (value >> 48) & 0xFF,
    (value >> 40) & 0xFF,
    (value >> 32) & 0xFF,
    (value >> 24) & 0xFF,
    (value >> 16) & 0xFF,
    (value >> 8) & 0xFF,
    value & 0xFF,
  ];
}

List<int> _string(String value) => utf8.encode(value);

List<int> _bytes(List<int> value) => value;

List<int> _bool(bool value) => [value ? 1 : 0];

List<int> _stringList(List<String> values) => [
  for (final value in values) ...[
    ..._varint(value.length),
    ...utf8.encode(value),
  ],
];

/// A `tt://` link built from TLV entries `(tag, value)` in order.
String ttLink(List<(int, List<int>)> fields) {
  final payload = <int>[
    for (final (tag, value) in fields) ...[
      ..._varint(tag),
      ..._varint(value.length),
      ...value,
    ],
  ];
  return 'tt://?${base64Url.encode(payload).replaceAll('=', '')}';
}

void main() {
  final full = [
    (0x00, _varint(2)),
    (0x01, _string('vpn.example.com')),
    (0x02, _string('1.2.3.4:443')),
    (0x03, _string('example.org')),
    (0x04, _bool(true)),
    (0x05, _string('premium')),
    (0x06, _string('s3cretPass')),
    (0x08, _bytes(ttCertificateDer)),
    (0x09, _varint(1)),
    (0x0C, _string('My TT node')),
  ];

  test('parses the v2 payload into a trusttunnel outbound', () {
    final outbound = SingBoxShareLink.parse(ttLink(full), core: SingBoxCore.lx);
    expect(outbound.type, 'trusttunnel');
    expect(outbound.json['server'], '1.2.3.4');
    expect(outbound.json['server_port'], 443);
    expect(outbound.json['username'], 'premium');
    expect(outbound.json['password'], 's3cretPass');
    expect(outbound.json.containsKey('quic'), isFalse);
    expect(outbound.tag, 'My TT node');
    final tls = outbound.json['tls'] as Map;
    expect(tls['enabled'], isTrue);
    expect(tls['server_name'], 'example.org');
    expect((tls['utls'] as Map)['fingerprint'], 'chrome');
    final pem = tls['certificate'] as String;
    expect(pem, startsWith('-----BEGIN CERTIFICATE-----\n'));
    expect(pem, endsWith('-----END CERTIFICATE-----\n'));
    expect(pem, contains('MIIBZzCC'));
  });

  test('http3 sets quic, drops utls and keeps the hostname SNI', () {
    final link = ttLink([
      (0x00, _varint(2)),
      (0x01, _string('vpn.example.com')),
      (0x02, _string('vpn.example.com:443')),
      (0x05, _string('u')),
      (0x06, _string('p')),
      (0x09, _varint(2)),
    ]);
    final json = SingBoxShareLink.parse(link, core: SingBoxCore.lx).json;
    expect(json['quic'], isTrue);
    final tls = json['tls'] as Map;
    expect(tls['server_name'], 'vpn.example.com');
    expect(tls.containsKey('utls'), isFalse);
  });

  test('flags and the no-IPv6 resolver reach the outbound', () {
    final link = ttLink([
      (0x01, _string('vpn.example.com')),
      (0x02, _string('vpn.example.com:443')),
      (0x04, _bool(false)),
      (0x05, _string('u')),
      (0x06, _string('p')),
      (0x07, _bool(true)),
      (0x0A, _bool(true)),
      (0x0D, _stringList(['1.1.1.1', 'tls://dns.example.com'])),
    ]);
    final json = SingBoxShareLink.parse(link, core: SingBoxCore.lx).json;
    expect((json['domain_resolver'] as Map)['strategy'], 'ipv4_only');
    expect((json['tls'] as Map)['insecure'], isTrue);
    // anti_dpi and dns_upstreams are not part of a sing-box outbound.
    expect(json.containsKey('fragment'), isFalse);
    expect(json.containsKey('dns'), isFalse);
  });

  test('several addresses: the first is the node', () {
    final link = ttLink([
      (0x01, _string('vpn.example.com')),
      (0x02, _string('203.0.113.1:443')),
      (0x02, _string('203.0.113.2:444')),
      (0x05, _string('u')),
      (0x06, _string('p')),
    ]);
    final json = SingBoxShareLink.parse(link, core: SingBoxCore.lx).json;
    expect(json['server'], '203.0.113.1');
    expect(json['server_port'], 443);
    expect(json['tag'], 'trusttunnel-203.0.113.1-443');
  });

  test('the standard core rejects the link', () {
    expect(() => SingBoxShareLink.parse(ttLink(full)), throwsFormatException);
    expect(
      () => SingBoxShareLink.parse(ttLink(full), core: SingBoxCore.standard),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('requires the sing-box-lx core'),
        ),
      ),
    );
  });

  test('subscription links and client_random rules fail clearly', () {
    final subscription = ttLink([
      (0x00, _varint(2)),
      (0x0E, _string('https://example.com/sub')),
    ]);
    expect(
      () => SingBoxShareLink.parse(subscription, core: SingBoxCore.lx),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('subscription'),
        ),
      ),
    );
    final clientRandom = ttLink([
      (0x01, _string('vpn.example.com')),
      (0x02, _string('1.2.3.4:443')),
      (0x05, _string('u')),
      (0x06, _string('p')),
      (0x0B, _string('aabb/32')),
    ]);
    expect(
      () => SingBoxShareLink.parse(clientRandom, core: SingBoxCore.lx),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('client_random'),
        ),
      ),
    );
  });

  test('malformed links fail with a message', () {
    expect(
      () => SingBoxShareLink.parse('tt://?!!!!!', core: SingBoxCore.lx),
      throwsFormatException,
    );
    expect(
      () => SingBoxShareLink.parse(
        'tt://user:pass@host:443',
        core: SingBoxCore.lx,
      ),
      throwsFormatException,
    );
    // Truncated TLV: a length that runs past the payload.
    expect(
      () => SingBoxShareLink.parse(
        'tt://?${base64Url.encode([0x01, 0x40, 10, 97, 98])}',
        core: SingBoxCore.lx,
      ),
      throwsFormatException,
    );
    // Missing required fields.
    expect(
      () => SingBoxShareLink.parse(
        ttLink([(0x01, _string('vpn.example.com'))]),
        core: SingBoxCore.lx,
      ),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('missing required fields'),
        ),
      ),
    );
    // A newer format version.
    expect(
      () => SingBoxShareLink.parse(
        ttLink([
          (0x00, _varint(3)),
          (0x01, _string('vpn.example.com')),
          (0x02, _string('1.2.3.4:443')),
          (0x05, _string('u')),
          (0x06, _string('p')),
        ]),
        core: SingBoxCore.lx,
      ),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('version 3'),
        ),
      ),
    );
  });

  test('subscriptions accept tt:// lines on the lx core', () {
    final content = [
      'trojan://secret@198.51.100.4:443#Trojan',
      ttLink(full),
    ].join('\n');
    final outbounds = SingBoxShareLink.parseSubscription(
      content,
      core: SingBoxCore.lx,
    );
    expect(outbounds, hasLength(2));
    expect(outbounds.last.type, 'trusttunnel');
    // On the standard core the entry is skipped.
    final standard = SingBoxShareLink.parseSubscription(content);
    expect(standard, hasLength(1));
    expect(standard.single.type, 'trojan');
  });

  test('the lx CLI accepts the generated configuration', () async {
    final outbound = SingBoxShareLink.parse(ttLink(full), core: SingBoxCore.lx);
    await expectSingBoxLxAccepts(
      const SingBoxConfigBuilder().build([outbound.json]),
    );
    await expectSingBoxRejects(
      const SingBoxConfigBuilder().build([outbound.json]),
    );
  });
}
