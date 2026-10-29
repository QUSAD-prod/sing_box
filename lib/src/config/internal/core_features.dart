// Which sing-box-lx features an outbound needs. Internal; see SingBoxCore.

import '../../models/core.dart';

/// The core the parsers assume when no core is given: the linked core after
/// `SingBox.initialize()`, [SingBoxCore.standard] before it.
SingBoxCore linkedCore = SingBoxCore.standard;

/// AmneziaWG fields of a `wireguard` endpoint (sing-box-lx) and how their
/// values are read: `int`, `range` (a number or `"N-M"`), `bool` or `string`
/// (verbatim, e.g. the case-sensitive `i1`-`i5` decoys).
const amneziaWgFieldKinds = {
  'jc': 'int',
  'jmin': 'int',
  'jmax': 'int',
  's1': 'int',
  's2': 'int',
  's3': 'int',
  's4': 'int',
  'h1': 'range',
  'h2': 'range',
  'h3': 'range',
  'h4': 'range',
  'i1': 'string',
  'i2': 'string',
  'i3': 'string',
  'i4': 'string',
  'i5': 'string',
  'id': 'string',
  'ip': 'string',
  'ib': 'string',
  'header_protection_key': 'string',
  'content_padding_addition': 'range',
  'rekey_after_time': 'range',
  'rekey_timeout': 'range',
  'reject_after_time': 'range',
  'keepalive_timeout': 'range',
  'max_handshake_attempts': 'range',
  'random_trailers': 'bool',
  'disable_cookies': 'bool',
};

/// The lx-only features [outbound] (an outbound or endpoint object) uses.
Set<SingBoxCoreFeature> coreFeaturesOf(Map<String, dynamic> outbound) {
  final features = <SingBoxCoreFeature>{};
  switch (outbound['type']) {
    case 'masque':
      features.add(SingBoxCoreFeature.masque);
    case 'trusttunnel':
      features.add(SingBoxCoreFeature.trustTunnel);
    case 'chain':
      features.add(SingBoxCoreFeature.chain);
    case 'wireguard':
      if (outbound.keys.any(amneziaWgFieldKinds.containsKey)) {
        features.add(SingBoxCoreFeature.amneziaWg);
      }
    case 'vless':
      final encryption = outbound['encryption'];
      if (encryption is String &&
          encryption.isNotEmpty &&
          encryption != 'none') {
        features.add(SingBoxCoreFeature.vlessEncryption);
      }
    case 'urltest':
      if (outbound['mode'] case 'round_robin' || 'failover') {
        features.add(SingBoxCoreFeature.loadBalancing);
      }
  }
  if (outbound['transport'] case {'type': 'xhttp'}) {
    features.add(SingBoxCoreFeature.xhttp);
  }
  if (outbound['tls'] case {
    'reality': {'key_share': final String share},
  } when share.isNotEmpty) {
    features.add(SingBoxCoreFeature.realityKeyShare);
  }
  return features;
}

/// Human readable name of [feature] for error messages.
String coreFeatureLabel(SingBoxCoreFeature feature) => switch (feature) {
  SingBoxCoreFeature.xhttp => 'The XHTTP transport',
  SingBoxCoreFeature.amneziaWg => 'AmneziaWG',
  SingBoxCoreFeature.masque => 'MASQUE',
  SingBoxCoreFeature.trustTunnel => 'TrustTunnel',
  SingBoxCoreFeature.vlessEncryption => 'VLESS encryption',
  SingBoxCoreFeature.realityKeyShare => 'REALITY key_share',
  SingBoxCoreFeature.chain => 'The chain outbound',
  SingBoxCoreFeature.loadBalancing => 'Round-robin / failover balancing',
  SingBoxCoreFeature.dnsServerGroup => 'DNS server groups',
  SingBoxCoreFeature.idleSuspend => 'Idle-suspend',
  SingBoxCoreFeature.observability => 'The lx command client queries',
};

/// The error for an outbound that needs features [core] does not have, or
/// `null` when [core] supports [outbound].
String? unsupportedByCore(Map<String, dynamic> outbound, SingBoxCore core) {
  for (final feature in coreFeaturesOf(outbound)) {
    if (!core.supports(feature)) {
      return '${coreFeatureLabel(feature)} ${SingBoxCore.requiresLxMessage}';
    }
  }
  return null;
}

/// Throws a [FormatException] when [core] cannot run [outbound].
void requireCore(
  Map<String, dynamic> outbound,
  SingBoxCore core, [
  Object? source,
]) {
  final error = unsupportedByCore(outbound, core);
  if (error != null) throw FormatException(error, source);
}
