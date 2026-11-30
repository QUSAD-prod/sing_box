# Config toolkit

Pure Dart sing-box 1.14 configuration toolkit of the plugin:

- [SingBoxShareLink] parses share links (`vless://`, `vmess://`, `trojan://`,
  `ss://`, `hysteria2://`, `tuic://`, `tt://`, …), WireGuard `.conf` files,
  subscriptions and Clash / mihomo YAML into sing-box outbounds and converts
  them back to links.
- [SingBoxConfigBuilder] wraps outbounds into a complete configuration (TUN
  inbound, DNS, routing, rule-sets, Clash API) or patches a user supplied
  configuration, and builds the configuration of the temporary probe core.
- [SingBoxRoutingRules] and [SingBoxRoutingRule] describe the built-in
  routing: modes, proxy/bypass/blocked lists, custom ordered rules,
  rule-sets and the IP version mode.
- [SingBoxConfigOptions] shapes the generated configuration (TUN options,
  DNS options, local proxy, proxy-only mode, probe address, …).

```dart
final outbound = SingBoxShareLink.parse('vless://…');
final config = const SingBoxConfigBuilder().build(
  [outbound.json],
  rules: const SingBoxRoutingRules(bypassCountries: ['ru'], blockAds: true),
);
```
