# Models

The data models of the plugin API:

- runtime: [SingBoxRuntimeInfo], [SingBoxCore], [SingBoxCoreFeature];
- connection: [SingBoxConnectionState], [SingBoxConnectionStatus],
  [SingBoxConnectionStats], [SingBoxConnection], [SingBoxOutboundGroup],
  [SingBoxClashMode];
- servers & subscriptions: [SingBoxServerConfig], [SingBoxSubscription];
- diagnostics: [SingBoxPingResult], [SingBoxLogEvent], [SingBoxCoreReport],
  [SingBoxSystemProxyStatus], [SingBoxNetworkQuality], [SingBoxStunResult],
  and the sing-box-lx observability models [SingBoxPoolSlot],
  [SingBoxRuleSnapshot] and [SingBoxDnsQuery];
- settings: [SingBoxSettings].

All models are immutable value types parsed from the platform channel
payloads and carry dartdoc for every field.
