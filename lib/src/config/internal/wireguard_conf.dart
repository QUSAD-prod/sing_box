// WireGuard / AmneziaWG `.conf` files (wg-quick, awg-quick, the Amnezia
// app's export). Internal; see SingBoxShareLink.parseWireGuardConfig.

import '../../models/core.dart';
import '../outbound.dart';
import 'core_features.dart';
import 'json_utils.dart';
import 'link_parser.dart';

final _interfaceHeader = RegExp(
  r'^\s*\[Interface\]\s*$',
  multiLine: true,
  caseSensitive: false,
);

/// Whether [text] looks like a WireGuard `.conf` file (has `[Interface]`).
bool isWireGuardConf(String text) => _interfaceHeader.hasMatch(text);

/// Parses a WireGuard / AmneziaWG configuration file into a `wireguard`
/// endpoint. `[Interface]` gives the keys, addresses, MTU and the AmneziaWG
/// fields (`Jc`, `S1`, `H1 = N-M`, `I1`, `HeaderProtectionKey`, …), every
/// `[Peer]` with an `Endpoint` a peer. `DNS`, `Table` and the wg-quick hooks
/// are ignored.
///
/// Throws a [FormatException] for a malformed file and when it needs
/// sing-box-lx features (AmneziaWG) that [core] (default: [linkedCore])
/// lacks.
SingBoxOutbound parseWireGuardConf(
  String text, {
  String? tag,
  SingBoxCore? core,
}) {
  final sections = <(String, Map<String, String>)>[];
  for (final raw in text.split(RegExp(r'\r\n|\r|\n'))) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#') || line.startsWith(';')) continue;
    final header = RegExp(r'^\[(\w+)\]$').firstMatch(line);
    if (header != null) {
      sections.add((header[1]!.toLowerCase(), {}));
      continue;
    }
    final eq = line.indexOf('=');
    if (eq <= 0 || sections.isEmpty) continue;
    // Keys are compared in lower case; values keep their case (keys, I1-I5).
    final key = line.substring(0, eq).trim().toLowerCase();
    final value = line.substring(eq + 1).trim();
    final values = sections.last.$2;
    // wg-quick allows repeating Address / AllowedIPs lines.
    values[key] =
        values.containsKey(key) && (key == 'address' || key == 'allowedips')
            ? '${values[key]},$value'
            : value;
  }
  final interface =
      sections.where((s) => s.$1 == 'interface').map((s) => s.$2).firstOrNull;
  if (interface == null) {
    throw FormatException('WireGuard config has no [Interface] section', text);
  }
  final privateKey = interface['privatekey'];
  if (privateKey == null || privateKey.isEmpty) {
    throw FormatException('WireGuard config has no PrivateKey', text);
  }
  final addresses = [
    for (final a in _list(interface['address']))
      if (normalizePrefix(a) case final String prefix) prefix,
  ];
  if (addresses.isEmpty) {
    throw FormatException('WireGuard config has no Address', text);
  }
  final peers = <Map<String, dynamic>>[];
  for (final (name, values) in sections) {
    if (name != 'peer') continue;
    final publicKey = values['publickey'];
    final endpoint = values['endpoint'];
    if (publicKey == null || publicKey.isEmpty || endpoint == null) continue;
    final (host, port) = _endpoint(endpoint, text);
    final allowed = [
      for (final a in _list(values['allowedips']))
        if (normalizePrefix(a) case final String prefix) prefix,
    ];
    final keepalive = intOrRange(values['persistentkeepalive']);
    peers.add({
      'address': host,
      'port': port,
      'public_key': publicKey,
      if (values['presharedkey'] case final psk? when psk.isNotEmpty)
        'pre_shared_key': psk,
      'allowed_ips': allowed.isEmpty ? ['0.0.0.0/0', '::/0'] : allowed,
      if (keepalive != null && keepalive != 0)
        'persistent_keepalive_interval': keepalive,
    });
  }
  if (peers.isEmpty) {
    throw FormatException(
      'WireGuard config has no [Peer] with an Endpoint',
      text,
    );
  }
  final mtu = readInt(interface['mtu']);
  final first = peers.first;
  final json = <String, dynamic>{
    'type': 'wireguard',
    'tag':
        (tag?.trim().isNotEmpty ?? false)
            ? tag!.trim()
            : 'wireguard-${first['address']}-${first['port']}',
    if (mtu != null && mtu > 0) 'mtu': mtu,
    'address': addresses,
    'private_key': privateKey,
    // AmneziaWG (sing-box-lx only; checked below).
    ...amneziaWgFields((key) => interface[key]),
    'peers': peers,
  };
  requireCore(json, core ?? linkedCore, text);
  return SingBoxOutbound.fromJson(json, name: tag?.trim());
}

List<String> _list(String? value) => [
  for (final item in (value ?? '').split(','))
    if (item.trim().isNotEmpty) item.trim(),
];

/// `host:port` or `[ipv6]:port`.
(String, int) _endpoint(String value, String text) {
  final v = value.trim();
  final String host;
  final String portText;
  if (v.startsWith('[')) {
    final end = v.indexOf(']');
    if (end < 0 || end + 1 >= v.length || v[end + 1] != ':') {
      throw FormatException('Invalid WireGuard Endpoint "$v"', text);
    }
    host = v.substring(1, end);
    portText = v.substring(end + 2);
  } else {
    final colon = v.lastIndexOf(':');
    if (colon <= 0) {
      throw FormatException('Invalid WireGuard Endpoint "$v"', text);
    }
    host = v.substring(0, colon);
    portText = v.substring(colon + 1);
  }
  final port = int.tryParse(portText);
  if (port == null || port <= 0 || port > 65535) {
    throw FormatException('Invalid WireGuard Endpoint port in "$v"', text);
  }
  return (requireHost(host, text), port);
}
