part of 'sing_box.dart';

/// The plugin API with the members that need the sing-box-lx core
/// ([SingBoxCore.lx]).
///
/// It is the same object as [SingBox.instance]:
///
/// ```dart
/// final singBox = SingBoxExtended.instance;
/// await singBox.initialize();
/// if (singBox.core == SingBoxCore.lx) { ... }
/// ```
///
/// Every lx-only member throws a [SingBoxUnsupportedException] ("requires
/// the sing-box-lx core") when the app links the standard core.
class SingBoxExtended extends SingBox {
  SingBoxExtended._() : super._();

  /// The single instance of the plugin API ([SingBox.instance]).
  static SingBoxExtended get instance => SingBox.instance as SingBoxExtended;

  /// [SingBox.connectToServers] with a [strategy] for the automatic group:
  ///
  /// * [SingBoxGroupStrategy.urlTest] (the default) measures the latency of
  ///   every profile and uses the fastest one;
  /// * [SingBoxGroupStrategy.roundRobin] balances the connections over a
  ///   rotating pool of profiles. Needs the sing-box-lx core: on the
  ///   standard core it throws a [SingBoxUnsupportedException].
  ///
  /// Disabled profiles, complete configs and profiles that need sing-box-lx
  /// features the linked [core] lacks are skipped, as in [SingBox.connectToServers].
  @override
  Future<void> connectToServers(
    List<SingBoxServerConfig> servers, {
    String? selectedId,
    SingBoxGroupStrategy strategy = SingBoxGroupStrategy.urlTest,
    bool requestPermission = true,
    bool waitUntilConnected = true,
    Duration timeout = SingBox.defaultConnectTimeout,
  }) async {
    if (strategy == SingBoxGroupStrategy.roundRobin && core != SingBoxCore.lx) {
      throw SingBoxUnsupportedException(SingBoxCore.requiresLxMessage);
    }
    return _connectToServers(
      servers,
      selectedId: selectedId,
      requestPermission: requestPermission,
      waitUntilConnected: waitUntilConnected,
      timeout: timeout,
      groupStrategy: strategy,
    );
  }
}
