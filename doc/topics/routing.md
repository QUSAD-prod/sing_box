# Routing

Rules are stored natively, applied to every generated or user supplied
config, and re-applied to a running tunnel immediately
(`SingBox.reloadOnRulesChange`).

```dart
await singBox.addAppToBypass('com.bank.app');        // Android: not via VPN
await singBox.setProxyApps(['org.telegram.messenger']); // Android: only these via VPN
await singBox.addBlockedApp('com.tracker.app');      // Android: traffic rejected
await singBox.addDomainToBypass('example.ru');
await singBox.addSubnetToBypass('10.0.0.0/8');
await singBox.addBlockedDomain('ads.example.com');
await singBox.setDnsServers(['https://1.1.1.1/dns-query', 'tls://8.8.8.8']);

await singBox.updateRoutingRules((r) => r.copyWith(
  bypassLan: true,
  bypassCountries: ['ru'], // geoip-ru + geosite-ru rule-sets go direct
  blockAds: true,          // geosite-category-ads-all
  blockQuic: true,         // apps fall back to TCP
  bittorrentDirect: true,  // torrents never use the VPN
));

await singBox.setIpVersion(SingBoxIpVersion.ipv4); // IPv4 only
```

## Routing mode

`SingBoxRoutingRules.mode` decides where traffic that no rule matches goes.
The lists work in both modes:

| Mode | Unmatched traffic | Typical use |
| --- | --- | --- |
| `SingBoxRoutingMode.proxyAll` (default) | through the proxy | "everything via VPN", optionally `bypassCountries: ['ru']` for "everything except Russian sites" |
| `SingBoxRoutingMode.proxyListed` | directly, resolved by the direct DNS server | "only blocked sites via VPN" with `blockedInCountries` / `proxyDomains` / `proxySubnets` |

```dart
// Only sites blocked in Russia (and example.org) use the VPN.
await singBox.setRoutingMode(SingBoxRoutingMode.proxyListed);
await singBox.updateRoutingRules(
  (r) => r.copyWith(blockedInCountries: ['ru']),
);
await singBox.addProxyDomain('example.org');
await singBox.addProxySubnet('203.0.113.0/24');
```

`blockedInCountries` supports `ru` (domains and IP ranges blocked in Russia
from [runetfreedom/russia-v2ray-rules-dat](https://github.com/runetfreedom/russia-v2ray-rules-dat))
and `cn` (sites outside mainland China). `bypassCountries: ['ru']` also
connects the sites that only work from inside Russia directly.

Rules are evaluated in this order: blocked apps, domains and ads → QUIC /
BitTorrent → Clash modes → custom rules → proxy lists → LAN → bypass lists →
the mode. A proxied list wins over a bypassed one: a blocked site on a
Russian IP address still uses the VPN when Russian sites are bypassed.

## Custom rules

`SingBoxRoutingRule` entries are evaluated in list order before the presets.
Destination conditions (domains, suffixes, keywords, regexes, IP CIDRs,
rule-sets) are alternatives; ports, apps, network and protocols must match
as well. Invalid entries are dropped, and a rule whose condition has no
valid entry left is skipped rather than matching too much.

```dart
await singBox.setCustomRules([
  const SingBoxRoutingRule(
    action: SingBoxRuleAction.direct,
    domainSuffixes: ['corp.example.com'],
    ipCidrs: ['10.20.0.0/16'],
  ),
  const SingBoxRoutingRule(
    action: SingBoxRuleAction.proxy,
    ruleSets: ['geosite-youtube', 'https://example.com/my-list.srs'],
  ),
  const SingBoxRoutingRule(
    action: SingBoxRuleAction.block,
    ports: ['25', '6881-6889'],
    network: SingBoxRuleNetwork.tcp,
  ),
]);

final json = await singBox.exportRoutingRules(); // backup / share
await singBox.importRoutingRules(json);
```

Rule-sets are SagerNet geosite / geoip tags (`geosite-youtube`, `geoip-us`,
see `SingBoxRuleSets`) or `https://` URLs of binary (`.srs`) or source
(`.json`) rule-sets. Protocol conditions (`quic`, `bittorrent`, `stun`, …)
need sniffing (`SingBoxConfigOptions.sniff`, on by default).

## Rule-set downloads

sing-box aborts the start when it cannot download a remote rule-set the
first time. So the plugin downloads the rule-sets itself into the working
directory (trying jsDelivr mirrors when GitHub is unreachable), and generated
configs read local files. If a rule-set cannot be downloaded, the rules that
need it are left out and the VPN still starts. Outdated files
(`SingBoxConfigOptions.ruleSetUpdateInterval`) are refreshed in the
background on connect and on app start, and a running tunnel picks them up
by itself.

```dart
for (final ruleSet in await singBox.getRuleSets()) {
  print('${ruleSet.tag}: ${ruleSet.lastError ?? ruleSet.updatedAt}');
}
await singBox.updateRuleSets(force: true); // download again now
singBox.manageRuleSets = false; // let sing-box download remote rule-sets
```

## IP version

`SingBoxRoutingRules.ipVersion`:

| Value | Effect |
| --- | --- |
| `SingBoxIpVersion.dual` (default) | IPv4 and IPv6; the preferred family is `SingBoxDnsOptions.strategy` (IPv4 first by default) |
| `SingBoxIpVersion.ipv4` | Names resolve to IPv4 only (`ipv4_only`) and IPv6 connections that would go through the proxy are rejected, so apps fall back to IPv4 at once. The TUN keeps its IPv6 address, so IPv6 traffic does not leak outside the VPN. Use it when the server or the network has no working IPv6. |
| `SingBoxIpVersion.ipv6` | Names resolve to IPv6 only (`ipv6_only`); sites without IPv6 cannot be opened by name, IPv4 addresses still work |

For user supplied configurations `dual` changes nothing; the other values
set `dns.strategy` and (IPv4 only) append the IPv6 reject rule after the
config's own rules.

Back to the [README](../../README.md)
