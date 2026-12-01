/// Models of the sing-box-lx command client observability
/// (`SingBoxExtended.getPool`, `getRules`, `watchDnsQueries`). The standard
/// core has none of these.
library;

/// One node of the round-robin rotation pool of a `urltest` group (see
/// [SingBoxGroupStrategy.roundRobin]): which outbound is in rotation and its
/// last measured delay. A non-round-robin group (or an unknown tag) has no
/// pool.
/// {@category Diagnostics}
class SingBoxPoolSlot {
  /// Creates a pool slot.
  const SingBoxPoolSlot({
    required this.slot,
    required this.tag,
    required this.delay,
  });

  /// Parses the map of the `getPool` method.
  factory SingBoxPoolSlot.fromMap(Map<dynamic, dynamic> map) {
    return SingBoxPoolSlot(
      slot: map['slot'] as int? ?? 0,
      tag: map['tag'] as String? ?? '',
      delay: map['delay'] as int? ?? 0,
    );
  }

  /// Position of the outbound in the rotation.
  final int slot;

  /// Tag of the outbound in rotation.
  final String tag;

  /// Last measured delay in milliseconds.
  final int delay;

  @override
  String toString() => 'SingBoxPoolSlot($slot, $tag, ${delay}ms)';
}

/// One entry of the routing rule table snapshot returned by
/// `SingBoxExtended.getRules()`: route rules and DNS rules of the running
/// core ([isDns] tells them apart).
/// {@category Diagnostics}
class SingBoxRuleSnapshot {
  /// Creates a rule snapshot.
  const SingBoxRuleSnapshot({
    required this.type,
    required this.payload,
    required this.action,
    required this.isDns,
  });

  /// Parses the map of the `getRules` method.
  factory SingBoxRuleSnapshot.fromMap(Map<dynamic, dynamic> map) {
    return SingBoxRuleSnapshot(
      type: map['type'] as String? ?? '',
      payload: map['payload'] as String? ?? '',
      action: map['action'] as String? ?? '',
      isDns: map['isDNS'] as bool? ?? false,
    );
  }

  /// The rule type (e.g. `domain_suffix`, `ip_cidr`, `protocol`).
  final String type;

  /// The matched value of the rule as text.
  final String payload;

  /// The rule action (`route`, `sniff`, `resolve`, `reject`, …).
  final String action;

  /// Whether this is a DNS rule (otherwise a route rule).
  final bool isDns;

  @override
  String toString() =>
      'SingBoxRuleSnapshot(${isDns ? 'dns' : 'route'}: $type $payload '
      '-> $action)';
}

/// A DNS resolution of the running core, reported by
/// `SingBoxExtended.watchDnsQueries()`.
/// {@category Diagnostics}
class SingBoxDnsQuery {
  /// Creates a DNS query event.
  const SingBoxDnsQuery({
    required this.domain,
    required this.queryType,
    required this.rcode,
    required this.ttl,
    required this.source,
    required this.failed,
    required this.error,
    required this.dnsServer,
    required this.dnsServerType,
    required this.fanned,
    required this.survival,
    required this.process,
    required this.answers,
  });

  /// Parses the event of the `sing_box/dns_queries` channel.
  factory SingBoxDnsQuery.fromMap(Map<dynamic, dynamic> map) {
    return SingBoxDnsQuery(
      domain: map['domain'] as String? ?? '',
      queryType: map['queryType'] as int? ?? 0,
      rcode: map['rcode'] as int? ?? 0,
      ttl: map['ttl'] as int? ?? 0,
      source: map['source'] as String? ?? '',
      failed: map['failed'] as bool? ?? false,
      error: map['error'] as String? ?? '',
      dnsServer: map['dnsServer'] as String? ?? '',
      dnsServerType: map['dnsServerType'] as String? ?? '',
      fanned: map['fanned'] as bool? ?? false,
      survival: map['survival'] as bool? ?? false,
      process: switch (map['process']) {
        final Map<dynamic, dynamic> process => SingBoxProcessInfo.fromMap(
          process,
        ),
        _ => null,
      },
      answers: [
        for (final answer in (map['answers'] as List? ?? const []))
          if (answer is Map)
            SingBoxDnsAnswer.fromMap(Map<dynamic, dynamic>.from(answer)),
      ],
    );
  }

  /// The queried domain.
  final String domain;

  /// The DNS record type number (A, AAAA, …).
  final int queryType;

  /// The response code of the resolution.
  final int rcode;

  /// The time to live of the answer, in seconds.
  final int ttl;

  /// The source of the query (the client that asked).
  final String source;

  /// Whether the resolution failed.
  final bool failed;

  /// The error message when [failed] is set.
  final String error;

  /// The DNS server that produced the answer.
  final String dnsServer;

  /// The type of [dnsServer] (e.g. `https`, `quic`, `group`).
  final String dnsServerType;

  /// Whether the query was fanned out to several servers.
  final bool fanned;

  /// Whether the query survived a failed group member (see
  /// `SingBoxCoreFeature.dnsServerGroup`).
  final bool survival;

  /// The process that made the query, when the core knows it (Android).
  final SingBoxProcessInfo? process;

  /// The resource records of the answer, in wire order (CNAME chain plus
  /// final addresses).
  final List<SingBoxDnsAnswer> answers;

  @override
  String toString() =>
      'SingBoxDnsQuery($domain, '
      '${failed ? 'failed: $error' : 'rcode $rcode, ttl $ttl'}, '
      'server $dnsServer)';
}

/// The process that issued a [SingBoxDnsQuery].
/// {@category Diagnostics}
class SingBoxProcessInfo {
  /// Creates process information.
  const SingBoxProcessInfo({
    required this.processId,
    required this.userId,
    required this.userName,
    required this.processPath,
  });

  /// Parses the `process` map of a [SingBoxDnsQuery].
  factory SingBoxProcessInfo.fromMap(Map<dynamic, dynamic> map) {
    return SingBoxProcessInfo(
      processId: map['processId'] as int? ?? 0,
      userId: map['userId'] as int? ?? 0,
      userName: map['userName'] as String? ?? '',
      processPath: map['processPath'] as String? ?? '',
    );
  }

  /// The OS process id.
  final int processId;

  /// The OS user id that owns the process.
  final int userId;

  /// The OS user name that owns the process.
  final String userName;

  /// The path of the process executable.
  final String processPath;

  @override
  String toString() => 'SingBoxProcessInfo($processId $processPath)';
}

/// One resource record of a [SingBoxDnsQuery] answer.
/// {@category Diagnostics}
class SingBoxDnsAnswer {
  /// Creates a DNS answer record.
  const SingBoxDnsAnswer({
    required this.name,
    required this.type,
    required this.rData,
    required this.ttl,
  });

  /// Parses an entry of the `answers` list of a [SingBoxDnsQuery].
  factory SingBoxDnsAnswer.fromMap(Map<dynamic, dynamic> map) {
    return SingBoxDnsAnswer(
      name: map['name'] as String? ?? '',
      type: map['type'] as int? ?? 0,
      rData: map['rData'] as String? ?? '',
      ttl: map['ttl'] as int? ?? 0,
    );
  }

  /// The record name (CNAME chain element or the queried name).
  final String name;

  /// The record type number (A, AAAA, CNAME, …).
  final int type;

  /// The record data as text.
  final String rData;

  /// The record time to live in seconds.
  final int ttl;

  @override
  String toString() => 'SingBoxDnsAnswer($name $type $rData ${ttl}s)';
}
