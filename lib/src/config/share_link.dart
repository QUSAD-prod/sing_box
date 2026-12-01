import '../models/core.dart';
import 'internal/link_parser.dart';
import 'internal/link_writer.dart';
import 'internal/subscription.dart';
import 'internal/wireguard_conf.dart';
import 'outbound.dart';

/// Parses proxy share links and subscriptions into sing-box outbounds, and
/// converts outbounds back to share links.
///
/// Supported link formats follow the de-facto standards used by v2rayN,
/// NekoBox, Hiddify and the Xray share link proposal:
///
/// | Scheme | Protocol | Notes |
/// |--------|----------|-------|
/// | `vless://` | VLESS | `security` none/tls/reality, `flow=xtls-rprx-vision`, transports tcp/ws/grpc/http(h2)/httpupgrade/quic; lx: `type=xhttp` (`mode`, `extra`), `encryption` |
/// | `vmess://` | VMess | v2rayN base64 JSON, Xray URL style and Shadowrocket style |
/// | `trojan://` | Trojan | TLS by default, same transports as VLESS |
/// | `ss://` | Shadowsocks | SIP002 (base64 or plain user info), legacy base64, `obfs-local`/`v2ray-plugin` plugins |
/// | `hysteria2://`, `hy2://` | Hysteria 2 | salamander obfs, port hopping (`mport`, `host:1000-2000`) |
/// | `hysteria://` | Hysteria (v1) | best effort, UDP protocol only |
/// | `tuic://` | TUIC v5 | `uuid:password` |
/// | `socks://`, `socks5://`, `socks4://`, `socks4a://` | SOCKS | plain or base64 user info |
/// | `http://`, `https://` | HTTP proxy | links with a path are rejected as web addresses |
/// | `anytls://` | AnyTLS | `password@host:port?sni=…` |
/// | `wireguard://`, `wg://` | WireGuard | sing-box **endpoint** ([SingBoxOutbound.isEndpoint]); lx: AmneziaWG `jc`, `jmin`, `jmax`, `s1`-`s4`, `h1`-`h4`, `i1`-`i5`, … |
/// | `tt://` | TrustTunnel | sing-box-lx only (`tt://?<payload>`, DEEP_LINK.md v2): the first address is the node, `custom_sni`/hostname → `tls.server_name`, the DER certificate chain becomes PEM, HTTP/3 → `quic`; `anti_dpi` and `dns_upstreams` are dropped, `subscription_url` and `client_random` links fail with a clear message |
///
/// WireGuard / AmneziaWG `.conf` files are read by [parseWireGuardConfig]
/// and [parseSubscription].
///
/// Features of the sing-box-lx core ([SingBoxCore.lx]): the XHTTP transport
/// (`type=xhttp` on VLESS, VMess and Trojan links; Xray's `extra` JSON is
/// converted, its `downloadSettings` dropped), VLESS `encryption`
/// (`mlkem768x25519plus.…`) and AmneziaWG. The parsers take the `core` to
/// target, by default the core of the app after `SingBox.initialize()` and
/// [SingBoxCore.standard] before it; for a core without the feature [parse]
/// throws a [FormatException] "… requires the sing-box-lx core" and
/// [parseSubscription] skips the entry.
///
/// Unsupported by sing-box and rejected with a [FormatException]: mKCP,
/// legacy XTLS flows, ShadowsocksR, TUIC v4 and Shadowsocks plugins other
/// than `obfs-local`/`v2ray-plugin`.
///
/// ```dart
/// final outbound = SingBoxShareLink.parse(
///   'vless://uuid@example.com:443?security=reality&sni=www.microsoft.com'
///   '&fp=chrome&pbk=KEY&sid=ab&flow=xtls-rprx-vision#Netherlands',
/// );
/// final servers = SingBoxShareLink.parseSubscription(responseBody);
/// final link = SingBoxShareLink.toLink(outbound.json);
/// ```
/// {@category Config toolkit}
abstract final class SingBoxShareLink {
  /// Link schemes accepted by [parse] (lower case, without `://`).
  static const schemes = supportedSchemes;

  /// Outbound types accepted by [toLink].
  static const linkTypes = writableTypes;

  /// Parses a single share [link] into an outbound.
  ///
  /// The outbound tag is [tag] if given, otherwise the link name
  /// (`#fragment`, VMess `ps`), otherwise `<type>-<server>-<port>`.
  ///
  /// Throws a [FormatException] with a descriptive message for malformed
  /// links, unknown schemes and features sing-box does not support, also
  /// for sing-box-lx features that [core] (see the class documentation)
  /// lacks.
  static SingBoxOutbound parse(String link, {String? tag, SingBoxCore? core}) =>
      parseShareLink(link, tag: tag, core: core);

  /// Like [parse] but returns `null` instead of throwing.
  static SingBoxOutbound? tryParse(
    String link, {
    String? tag,
    SingBoxCore? core,
  }) {
    try {
      return parseShareLink(link, tag: tag, core: core);
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  /// Parses a WireGuard / AmneziaWG configuration file (wg-quick /
  /// awg-quick `.conf` with `[Interface]` and `[Peer]` sections, as the
  /// Amnezia app exports it) into a `wireguard` endpoint. The AmneziaWG keys
  /// of `[Interface]` (`Jc`, `Jmin`, `Jmax`, `S1`-`S4`, `H1`-`H4` incl.
  /// `N-M` ranges, `I1`-`I5`, AWG 3 `HeaderProtectionKey`, …) need the
  /// sing-box-lx core.
  ///
  /// The tag is [tag] if given, otherwise `wireguard-<server>-<port>`.
  /// Throws a [FormatException] for a malformed file or an AmneziaWG file
  /// on a core without AmneziaWG.
  static SingBoxOutbound parseWireGuardConfig(
    String text, {
    String? tag,
    SingBoxCore? core,
  }) => parseWireGuardConf(text, tag: tag, core: core);

  /// Whether [text] looks like a WireGuard `.conf` file.
  static bool isWireGuardConfig(String text) => isWireGuardConf(text);

  /// Whether [link] uses a supported scheme.
  ///
  /// Only the scheme is checked; use [tryParse] to validate the whole link.
  static bool isSupported(String link) {
    final scheme = schemeOf(link);
    return scheme != null && supportedSchemes.contains(scheme);
  }

  /// Parses subscription [content] into outbounds with unique tags.
  ///
  /// Accepted formats:
  ///
  /// * share links, one per line (CRLF/LF, blank lines and `#`/`//`
  ///   comments are ignored);
  /// * the same list encoded as base64 (standard or URL-safe, with or
  ///   without padding, possibly wrapped across lines), also per line;
  /// * a sing-box configuration JSON: its proxy outbounds and endpoints are
  ///   taken (groups, `direct`, `block` and `dns` are skipped, legacy
  ///   WireGuard outbounds are converted to endpoints);
  /// * a JSON array of outbound objects (or of share link strings) and a
  ///   single outbound object;
  /// * a SIP008 Shadowsocks JSON document (`{"servers": [...]}`);
  /// * a WireGuard / AmneziaWG `.conf` file ([parseWireGuardConfig]);
  /// * a Clash / mihomo YAML configuration: its `proxies` (ss with obfs /
  ///   v2ray-plugin, vmess, vless with REALITY and Vision, trojan, hysteria,
  ///   hysteria2, tuic v5, wireguard, socks5, http, anytls, ssh; ws, grpc,
  ///   h2, http and HTTPUpgrade transports, `smux`) are converted;
  ///   `proxy-groups`, `rules` and `dns` are ignored.
  ///
  /// Invalid lines and unsupported entries (for example ShadowsocksR,
  /// Snell or `dialer-proxy` chains, and sing-box-lx features such as XHTTP
  /// that [core] lacks, see the class documentation) are skipped. Duplicate
  /// tags get a ` (2)`, ` (3)`, … suffix. Returns an empty list when nothing
  /// usable is found.
  static List<SingBoxOutbound> parseSubscription(
    String content, {
    SingBoxCore? core,
  }) => parseSubscriptionContent(content, core: core);

  /// Converts a sing-box outbound (or WireGuard endpoint) object to a share
  /// link, using the formats understood by [parse].
  ///
  /// Supported types are listed in [linkTypes]: `vless`, `vmess`
  /// (v2rayN JSON), `trojan`, `shadowsocks` (SIP002), `hysteria2`,
  /// `hysteria`, `tuic`, `socks`, `http`, `anytls` and `wireguard`. The tag
  /// becomes the link name. Options without a link representation (e.g.
  /// multiplex, dial fields) are dropped.
  ///
  /// Throws an [UnsupportedError] for other types or transports and an
  /// [ArgumentError] when the object has no server.
  static String toLink(Map<String, dynamic> outbound) =>
      writeShareLink(outbound);
}
