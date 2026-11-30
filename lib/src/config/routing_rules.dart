import 'internal/json_utils.dart';
import 'routing_rule.dart';

/// Which IP versions the VPN uses ([SingBoxRoutingRules.ipVersion]).
///
/// | Value | DNS (`dns.strategy`) | Connections |
/// |-------|----------------------|-------------|
/// | [dual] | both, preferring `SingBoxDnsOptions.strategy` | IPv4 and IPv6 |
/// | [ipv4] | `ipv4_only` | IPv6 connections that would go through the proxy are rejected |
/// | [ipv6] | `ipv6_only` | IPv4 addresses still work, but names resolve to IPv6 only |
/// {@category Routing}
enum SingBoxIpVersion {
  /// IPv4 and IPv6 (the default). Which family is preferred when a name has
  /// both is set by `SingBoxDnsOptions.strategy` (IPv4 by default).
  dual,

  /// IPv4 only. Names resolve to IPv4 addresses and IPv6 connections that
  /// would otherwise go through the proxy are rejected, so apps fall back to
  /// IPv4 at once. Use it when a server or network has no working IPv6.
  ///
  /// The TUN interface keeps its IPv6 address, so IPv6 traffic is still
  /// captured and cannot leave outside the VPN.
  ipv4,

  /// IPv6 only. Names resolve to IPv6 addresses (sites without IPv6 cannot
  /// be opened by name); connections to IPv4 addresses still work. Requires
  /// `SingBoxTunOptions.enableIpv6` (the default).
  ipv6;

  /// Returns the value whose [name] equals [name] (case-insensitive), or
  /// [dual] when nothing matches.
  static SingBoxIpVersion fromName(String? name) {
    final normalized = name?.trim().toLowerCase();
    for (final value in values) {
      if (value.name == normalized) return value;
    }
    return dual;
  }
}

/// Where traffic goes when no rule matches it ([SingBoxRoutingRules.mode]).
/// {@category Routing}
enum SingBoxRoutingMode {
  /// Everything goes through the proxy except the bypass lists (the
  /// default): [SingBoxRoutingRules.bypassDomains],
  /// [SingBoxRoutingRules.bypassSubnets], [SingBoxRoutingRules.bypassCountries]
  /// and the LAN.
  proxyAll,

  /// Only the proxy lists go through the proxy:
  /// [SingBoxRoutingRules.proxyDomains], [SingBoxRoutingRules.proxySubnets]
  /// and the resources blocked in [SingBoxRoutingRules.blockedInCountries].
  /// Everything else is connected directly and resolved with the direct DNS
  /// server.
  proxyListed;

  /// Returns the value whose [name] equals [name] (case-insensitive), or
  /// [proxyAll] when nothing matches.
  static SingBoxRoutingMode fromName(String? name) {
    final normalized = name?.trim().toLowerCase();
    for (final value in values) {
      if (value.name.toLowerCase() == normalized) return value;
    }
    return proxyAll;
  }
}

/// User routing preferences applied on top of any server configuration:
/// the routing mode, per-app split tunneling, proxied, bypassed and blocked
/// domains/subnets, country lists, custom DNS servers and ad blocking.
///
/// `SingBoxConfigBuilder` translates the rules into sing-box fields:
///
/// | Rule | sing-box |
/// |------|----------|
/// | [mode] | `route.final` (`proxy` or `direct`) and `dns.final` |
/// | [proxyApps] | TUN `include_package` (only these apps use the VPN) |
/// | [bypassApps] | TUN `exclude_package` (ignored when [proxyApps] is set) |
/// | [blockedApps] | route rule `package_name` → `reject` |
/// | [proxyDomains] | route rule `domain_suffix` → `proxy`, DNS via the remote resolver |
/// | [proxySubnets] | route rule `ip_cidr` → `proxy` |
/// | [blockedInCountries] | remote rule-sets of resources blocked in the country (e.g. `geosite-ru-blocked`, `geoip-ru-blocked`) → `proxy` |
/// | [bypassDomains] | route rule `domain_suffix` → `direct`, DNS via the direct resolver |
/// | [blockedDomains] | route rule `domain_suffix` → `reject`, DNS answered `NXDOMAIN` |
/// | [bypassSubnets] | TUN `route_exclude_address` + route rule `ip_cidr` → `direct` |
/// | [bypassLan] | route rule `ip_is_private` → `direct` |
/// | [bypassCountries] | remote rule-sets `geoip-<cc>` (+ geosite where available) → `direct` |
/// | [blockAds] | rule-set `geosite-category-ads-all` → `reject` |
/// | [blockQuic] | route rule `protocol: quic` (UDP 443 without sniffing) → `reject` |
/// | [bittorrentDirect] | route rule `protocol: bittorrent` → `direct` |
/// | [customRules] | one route rule (and DNS rule for domains) per [SingBoxRoutingRule] |
/// | [dnsServers] | replace the remote (proxied) DNS server |
/// | [ipVersion] | `dns.strategy` and, for IPv4 only, a route rule `ip_version: 6` → `reject` |
///
/// Rules are evaluated in this order: blocked apps, domains and ads; QUIC
/// blocking and BitTorrent; the Clash modes; the [customRules] in list
/// order; the proxy lists; the LAN; the bypass lists; then [mode] decides.
/// A proxied list therefore wins over a bypassed one: a site blocked in
/// Russia stays proxied even when its IP address is Russian and
/// `bypassCountries` contains `ru`.
///
/// Invalid entries (malformed domains, CIDRs, package names, unknown country
/// codes) are skipped by the builder instead of producing a broken config.
///
/// ```dart
/// // Everything through the proxy except Russian sites.
/// const rules = SingBoxRoutingRules(
///   bypassApps: ['com.android.vending'],
///   bypassDomains: ['example.com', 'intranet.local'],
///   blockedDomains: ['ads.example.net'],
///   bypassCountries: ['ru'],
///   dnsServers: ['tls://1.1.1.1'],
///   blockAds: true,
/// );
///
/// // Only sites blocked in Russia (and example.org) through the proxy.
/// const listed = SingBoxRoutingRules(
///   mode: SingBoxRoutingMode.proxyListed,
///   blockedInCountries: ['ru'],
///   proxyDomains: ['example.org'],
/// );
/// ```
/// {@category Routing}
class SingBoxRoutingRules {
  /// Creates routing rules. [mode] defaults to
  /// [SingBoxRoutingMode.proxyAll], every list to empty, [bypassLan] to
  /// `true`, [blockAds], [blockQuic] and [bittorrentDirect] to `false` and
  /// [ipVersion] to [SingBoxIpVersion.dual].
  const SingBoxRoutingRules({
    this.mode = SingBoxRoutingMode.proxyAll,
    this.bypassApps = const [],
    this.proxyApps = const [],
    this.proxyDomains = const [],
    this.proxySubnets = const [],
    this.bypassDomains = const [],
    this.bypassSubnets = const [],
    this.blockedApps = const [],
    this.blockedDomains = const [],
    this.dnsServers = const [],
    this.bypassLan = true,
    this.bypassCountries = const [],
    this.blockedInCountries = const [],
    this.blockAds = false,
    this.blockQuic = false,
    this.bittorrentDirect = false,
    this.customRules = const [],
    this.ipVersion = SingBoxIpVersion.dual,
  });

  /// Where traffic that no rule matches goes: through the proxy (default)
  /// or directly. See [SingBoxRoutingMode].
  final SingBoxRoutingMode mode;

  /// Android package names whose traffic does not enter the VPN
  /// (TUN `exclude_package`). Ignored when [proxyApps] is not empty.
  /// Has no effect on iOS.
  final List<String> bypassApps;

  /// Android package names that are the **only** apps using the VPN
  /// (TUN `include_package`). When not empty, [bypassApps] is ignored.
  /// Has no effect on iOS.
  final List<String> proxyApps;

  /// Domain suffixes always connected through the proxy and resolved with
  /// the remote DNS server, in any [mode]. `example.com` also matches
  /// `www.example.com`.
  final List<String> proxyDomains;

  /// Subnets (CIDR, or plain IP addresses) always connected through the
  /// proxy, in any [mode].
  final List<String> proxySubnets;

  /// Domain suffixes connected directly and resolved with the direct DNS
  /// server. `example.com` also matches `www.example.com`.
  final List<String> bypassDomains;

  /// Subnets (CIDR, or plain IP addresses) connected directly and excluded
  /// from the TUN routes.
  final List<String> bypassSubnets;

  /// Android package names whose connections are rejected.
  final List<String> blockedApps;

  /// Domain suffixes whose DNS queries and connections are rejected.
  final List<String> blockedDomains;

  /// Custom remote DNS servers replacing the default remote resolver. The
  /// first entry answers queries; the others are added as additional
  /// servers. Supported formats: `1.1.1.1`, `1.1.1.1:53`, `udp://…`,
  /// `tcp://8.8.8.8:53`, `tls://1.1.1.1`, `https://dns.google/dns-query`,
  /// `quic://…`, `h3://…`, `dhcp://auto` and `local`.
  final List<String> dnsServers;

  /// Whether private and local network addresses (RFC 1918, link-local,
  /// loopback, …) and LAN host names are connected directly.
  final bool bypassLan;

  /// ISO 3166-1 alpha-2 country codes (e.g. `ru`, `cn`, `ir`) whose IP
  /// ranges and, where a curated list exists, domains are connected directly.
  /// See `SingBoxRuleSets.countryRuleSets`.
  final List<String> bypassCountries;

  /// Country codes whose lists of blocked resources are connected through
  /// the proxy, in any [mode]: `ru` (sites and IP ranges blocked in Russia,
  /// from runetfreedom/russia-v2ray-rules-dat) and `cn` (sites outside
  /// China). See `SingBoxRuleSets.blockedCountryTags`; other codes are
  /// skipped. Usually combined with [SingBoxRoutingMode.proxyListed].
  final List<String> blockedInCountries;

  /// Whether connections to known advertising domains are rejected
  /// (`geosite-category-ads-all`).
  final bool blockAds;

  /// Whether QUIC (HTTP/3) is rejected for all connections, so browsers and
  /// apps fall back to TCP at once. Helps with proxies that carry UDP poorly.
  /// Matches the sniffed `quic` protocol, or UDP port 443 when
  /// `SingBoxConfigOptions.sniff` is disabled.
  final bool blockQuic;

  /// Whether BitTorrent traffic is always connected directly, never through
  /// the proxy. Needs `SingBoxConfigOptions.sniff` (ignored without it).
  final bool bittorrentDirect;

  /// User defined rules evaluated in list order before the proxy and bypass
  /// lists. See [SingBoxRoutingRule].
  final List<SingBoxRoutingRule> customRules;

  /// Which IP versions are used: IPv4 and IPv6 (default), IPv4 only or IPv6
  /// only. See [SingBoxIpVersion].
  final SingBoxIpVersion ipVersion;

  /// Whether no rule differs from the defaults.
  bool get isDefault => this == const SingBoxRoutingRules();

  /// Converts the rules to a JSON-safe map whose keys are the field names.
  Map<String, dynamic> toMap() => {
    'mode': mode.name,
    'bypassApps': List<String>.of(bypassApps),
    'proxyApps': List<String>.of(proxyApps),
    'proxyDomains': List<String>.of(proxyDomains),
    'proxySubnets': List<String>.of(proxySubnets),
    'bypassDomains': List<String>.of(bypassDomains),
    'bypassSubnets': List<String>.of(bypassSubnets),
    'blockedApps': List<String>.of(blockedApps),
    'blockedDomains': List<String>.of(blockedDomains),
    'dnsServers': List<String>.of(dnsServers),
    'bypassLan': bypassLan,
    'bypassCountries': List<String>.of(bypassCountries),
    'blockedInCountries': List<String>.of(blockedInCountries),
    'blockAds': blockAds,
    'blockQuic': blockQuic,
    'bittorrentDirect': bittorrentDirect,
    'customRules': [for (final rule in customRules) rule.toMap()],
    'ipVersion': ipVersion.name,
  };

  /// Creates rules from a map produced by [toMap].
  ///
  /// Unknown keys are ignored, non-string list items and custom rules without
  /// a valid action are dropped and missing or malformed values fall back to
  /// the defaults.
  factory SingBoxRoutingRules.fromMap(Map<dynamic, dynamic> map) {
    final customRules = map['customRules'];
    return SingBoxRoutingRules(
      mode: SingBoxRoutingMode.fromName(readString(map['mode'])),
      bypassApps: readStringList(map['bypassApps']),
      proxyApps: readStringList(map['proxyApps']),
      proxyDomains: readStringList(map['proxyDomains']),
      proxySubnets: readStringList(map['proxySubnets']),
      bypassDomains: readStringList(map['bypassDomains']),
      bypassSubnets: readStringList(map['bypassSubnets']),
      blockedApps: readStringList(map['blockedApps']),
      blockedDomains: readStringList(map['blockedDomains']),
      dnsServers: readStringList(map['dnsServers']),
      bypassLan: readBool(map['bypassLan']) ?? true,
      bypassCountries: readStringList(map['bypassCountries']),
      blockedInCountries: readStringList(map['blockedInCountries']),
      blockAds: readBool(map['blockAds']) ?? false,
      blockQuic: readBool(map['blockQuic']) ?? false,
      bittorrentDirect: readBool(map['bittorrentDirect']) ?? false,
      customRules: [
        if (customRules is List)
          for (final rule in customRules.whereType<Map<dynamic, dynamic>>())
            if (SingBoxRoutingRule.tryFromMap(rule) case final parsed?) parsed,
      ],
      ipVersion: SingBoxIpVersion.fromName(readString(map['ipVersion'])),
    );
  }

  /// Returns a copy with the given fields replaced.
  SingBoxRoutingRules copyWith({
    SingBoxRoutingMode? mode,
    List<String>? bypassApps,
    List<String>? proxyApps,
    List<String>? proxyDomains,
    List<String>? proxySubnets,
    List<String>? bypassDomains,
    List<String>? bypassSubnets,
    List<String>? blockedApps,
    List<String>? blockedDomains,
    List<String>? dnsServers,
    bool? bypassLan,
    List<String>? bypassCountries,
    List<String>? blockedInCountries,
    bool? blockAds,
    bool? blockQuic,
    bool? bittorrentDirect,
    List<SingBoxRoutingRule>? customRules,
    SingBoxIpVersion? ipVersion,
  }) {
    return SingBoxRoutingRules(
      mode: mode ?? this.mode,
      bypassApps: bypassApps ?? this.bypassApps,
      proxyApps: proxyApps ?? this.proxyApps,
      proxyDomains: proxyDomains ?? this.proxyDomains,
      proxySubnets: proxySubnets ?? this.proxySubnets,
      bypassDomains: bypassDomains ?? this.bypassDomains,
      bypassSubnets: bypassSubnets ?? this.bypassSubnets,
      blockedApps: blockedApps ?? this.blockedApps,
      blockedDomains: blockedDomains ?? this.blockedDomains,
      dnsServers: dnsServers ?? this.dnsServers,
      bypassLan: bypassLan ?? this.bypassLan,
      bypassCountries: bypassCountries ?? this.bypassCountries,
      blockedInCountries: blockedInCountries ?? this.blockedInCountries,
      blockAds: blockAds ?? this.blockAds,
      blockQuic: blockQuic ?? this.blockQuic,
      bittorrentDirect: bittorrentDirect ?? this.bittorrentDirect,
      customRules: customRules ?? this.customRules,
      ipVersion: ipVersion ?? this.ipVersion,
    );
  }

  static bool _listEquals<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is SingBoxRoutingRules &&
      other.mode == mode &&
      _listEquals(other.bypassApps, bypassApps) &&
      _listEquals(other.proxyApps, proxyApps) &&
      _listEquals(other.proxyDomains, proxyDomains) &&
      _listEquals(other.proxySubnets, proxySubnets) &&
      _listEquals(other.bypassDomains, bypassDomains) &&
      _listEquals(other.bypassSubnets, bypassSubnets) &&
      _listEquals(other.blockedApps, blockedApps) &&
      _listEquals(other.blockedDomains, blockedDomains) &&
      _listEquals(other.dnsServers, dnsServers) &&
      other.bypassLan == bypassLan &&
      _listEquals(other.bypassCountries, bypassCountries) &&
      _listEquals(other.blockedInCountries, blockedInCountries) &&
      other.blockAds == blockAds &&
      other.blockQuic == blockQuic &&
      other.bittorrentDirect == bittorrentDirect &&
      _listEquals(other.customRules, customRules) &&
      other.ipVersion == ipVersion;

  @override
  int get hashCode => Object.hash(
    mode,
    Object.hashAll(bypassApps),
    Object.hashAll(proxyApps),
    Object.hashAll(proxyDomains),
    Object.hashAll(proxySubnets),
    Object.hashAll(bypassDomains),
    Object.hashAll(bypassSubnets),
    Object.hashAll(blockedApps),
    Object.hashAll(blockedDomains),
    Object.hashAll(dnsServers),
    bypassLan,
    Object.hashAll(bypassCountries),
    Object.hashAll(blockedInCountries),
    blockAds,
    blockQuic,
    bittorrentDirect,
    Object.hashAll(customRules),
    ipVersion,
  );

  @override
  String toString() => 'SingBoxRoutingRules(${toMap()})';
}
