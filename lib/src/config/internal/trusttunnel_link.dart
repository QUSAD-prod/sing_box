/// TrustTunnel `tt://` deep links (TrustTunnel DEEP_LINK.md, version 2):
/// `tt://?<base64url-encoded TLV payload>`.
library;

import 'dart:convert';

/// The upstream protocol of a [TrustTunnelLink].
enum TrustTunnelUpstreamProtocol {
  /// HTTP/2 over TLS (`upstream_protocol = "http2"`).
  http2,

  /// HTTP/3 over QUIC (`upstream_protocol = "http3"`).
  http3,
}

/// The decoded fields of a TrustTunnel deep link, before the mapping to a
/// sing-box `trusttunnel` outbound.
class TrustTunnelLink {
  /// Creates the decoded link.
  const TrustTunnelLink({
    required this.version,
    required this.hostname,
    required this.addresses,
    this.customSni,
    required this.hasIpv6,
    required this.username,
    required this.password,
    required this.skipVerification,
    this.certificate,
    required this.upstreamProtocol,
    required this.antiDpi,
    this.clientRandomPrefix,
    this.name,
    required this.dnsUpstreams,
    this.subscriptionUrl,
    this.clientRandomAuthKey,
  });

  /// Deep link format version (tag `0x00`).
  final int version;

  /// The endpoint host name, used as the TLS SNI (tag `0x01`).
  final String hostname;

  /// `address:port` entries, one TLV each (tag `0x02`).
  final List<String> addresses;

  /// Explicit SNI (tag `0x03`).
  final String? customSni;

  /// Whether the endpoint accepts IPv6 destinations (tag `0x04`).
  final bool hasIpv6;

  /// Authentication username (tag `0x05`).
  final String username;

  /// Authentication password (tag `0x06`).
  final String password;

  /// `skip_verification` of the official client (tag `0x07`).
  final bool skipVerification;

  /// Concatenated DER-encoded certificates of the chain (tag `0x08`).
  final List<int>? certificate;

  /// HTTP/2 or HTTP/3 (tag `0x09`).
  final TrustTunnelUpstreamProtocol upstreamProtocol;

  /// Anti-DPI ClientHello splitting (tag `0x0A`).
  final bool antiDpi;

  /// TLS `client_random` prefix the endpoint requires (tag `0x0B`).
  final String? clientRandomPrefix;

  /// Human-readable server name (tag `0x0C`).
  final String? name;

  /// DNS upstreams of the official client (tag `0x0D`).
  final List<String> dnsUpstreams;

  /// Subscription URL; static fields are optional fallbacks (tag `0x0E`).
  final String? subscriptionUrl;

  /// TLS `client_random` auth key (tag `0x0F`).
  final String? clientRandomAuthKey;
}

/// Maximum deep link format version this parser supports.
const maxTrustTunnelLinkVersion = 2;

/// Decodes the payload of a `tt://` deep [link] into its fields.
///
/// Throws a [FormatException] for a malformed link, a truncated or invalid
/// payload and for a format version newer than
/// [maxTrustTunnelLinkVersion].
TrustTunnelLink decodeTrustTunnelLink(String link) {
  final trimmed = link.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.scheme.toLowerCase() != 'tt') {
    throw FormatException('Not a TrustTunnel link (expected "tt://")', link);
  }
  if (uri.host.isNotEmpty || uri.userInfo.isNotEmpty || uri.path.isNotEmpty) {
    throw FormatException(
      'Unsupported TrustTunnel link format (expected "tt://?<payload>")',
      link,
    );
  }
  final payload = uri.query;
  final List<int> bytes;
  try {
    bytes = base64Url.decode(base64Url.normalize(payload));
  } on FormatException catch (e) {
    throw FormatException('Invalid TrustTunnel link payload: ${e.message}');
  }

  var version = 0;
  String? hostname;
  final addresses = <String>[];
  String? customSni;
  var hasIpv6 = true;
  String? username;
  String? password;
  var skipVerification = false;
  List<int>? certificate;
  var upstreamProtocol = TrustTunnelUpstreamProtocol.http2;
  var antiDpi = false;
  String? clientRandomPrefix;
  String? name;
  final dnsUpstreams = <String>[];
  String? subscriptionUrl;
  String? clientRandomAuthKey;

  var offset = 0;
  while (offset < bytes.length) {
    final tag = _readVarint(bytes, offset);
    offset = tag.next;
    final length = _readVarint(bytes, offset);
    offset = length.next;
    final end = offset + length.value;
    if (end > bytes.length) {
      throw FormatException(
        'Truncated TrustTunnel link payload (field 0x'
        '${tag.value.toRadixString(16).padLeft(2, '0')})',
      );
    }
    final value = bytes.sublist(offset, end);
    offset = end;
    switch (tag.value) {
      case 0x00:
        version = _readVarint(value, 0).value;
      case 0x01:
        hostname = utf8.decode(value);
      case 0x02:
        addresses.add(utf8.decode(value));
      case 0x03:
        customSni = utf8.decode(value);
      case 0x04:
        hasIpv6 = _readBool(value);
      case 0x05:
        username = utf8.decode(value);
      case 0x06:
        password = utf8.decode(value);
      case 0x07:
        skipVerification = _readBool(value);
      case 0x08:
        certificate = value;
      case 0x09:
        upstreamProtocol = switch (_readVarint(value, 0).value) {
          0x01 => TrustTunnelUpstreamProtocol.http2,
          0x02 => TrustTunnelUpstreamProtocol.http3,
          final other =>
            throw FormatException(
              'Unknown TrustTunnel upstream protocol 0x'
              '${other.toRadixString(16)}',
            ),
        };
      case 0x0A:
        antiDpi = _readBool(value);
      case 0x0B:
        clientRandomPrefix = utf8.decode(value);
      case 0x0C:
        name = utf8.decode(value);
      case 0x0D:
        dnsUpstreams.addAll(_readStringList(value));
      case 0x0E:
        subscriptionUrl = utf8.decode(value);
      case 0x0F:
        clientRandomAuthKey = utf8.decode(value);
      default:
        // Unknown tags are ignored for forward compatibility.
        break;
    }
  }
  if (version > maxTrustTunnelLinkVersion) {
    throw FormatException(
      'TrustTunnel link version $version is newer than supported '
      '$maxTrustTunnelLinkVersion',
    );
  }
  return TrustTunnelLink(
    version: version,
    hostname: hostname ?? '',
    addresses: addresses,
    customSni: customSni,
    hasIpv6: hasIpv6,
    username: username ?? '',
    password: password ?? '',
    skipVerification: skipVerification,
    certificate: certificate,
    upstreamProtocol: upstreamProtocol,
    antiDpi: antiDpi,
    clientRandomPrefix: clientRandomPrefix,
    name: name,
    dnsUpstreams: dnsUpstreams,
    subscriptionUrl: subscriptionUrl,
    clientRandomAuthKey: clientRandomAuthKey,
  );
}

/// Reads a TLS (RFC 9000 §16) variable-length integer at [offset]; returns
/// the value and the offset after the integer.
({int value, int next}) _readVarint(List<int> bytes, int offset) {
  if (offset >= bytes.length) {
    throw const FormatException('Truncated TrustTunnel link payload');
  }
  final first = bytes[offset];
  final size = 1 << (first >> 6);
  if (offset + size > bytes.length) {
    throw const FormatException('Truncated TrustTunnel link payload');
  }
  var value = first & 0x3F;
  for (var i = 1; i < size; i++) {
    value = (value << 8) | bytes[offset + i];
  }
  return (value: value, next: offset + size);
}

bool _readBool(List<int> value) {
  if (value.isEmpty) {
    throw const FormatException('Truncated TrustTunnel link payload');
  }
  return value[0] != 0;
}

List<String> _readStringList(List<int> value) {
  final result = <String>[];
  var offset = 0;
  while (offset < value.length) {
    final length = _readVarint(value, offset);
    offset = length.next;
    final end = offset + length.value;
    if (end > value.length) {
      throw const FormatException('Truncated TrustTunnel link payload');
    }
    result.add(utf8.decode(value.sublist(offset, end)));
    offset = end;
  }
  return result;
}

/// Converts a concatenated DER certificate chain of a TrustTunnel link to
/// the PEM text sing-box expects in `tls.certificate`.
String derChainToPem(List<int> der) {
  final base64 = base64Encode(der);
  final buffer = StringBuffer();
  for (var start = 0; start < base64.length; start += 64) {
    buffer.writeln(
      base64.substring(
        start,
        start + 64 > base64.length ? base64.length : start + 64,
      ),
    );
  }
  return '-----BEGIN CERTIFICATE-----\n'
      '${buffer.toString()}'
      '-----END CERTIFICATE-----\n';
}
