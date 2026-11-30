// The example keeps `package:flutter/material.dart` so that it still
// builds with the plugin's minimum Flutter (3.29); the replacement
// `package:material_ui/material_ui.dart` arrived in newer versions.
// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:sing_box/sing_box.dart';

import 'format.dart';
import 'ui.dart';

/// Settings, permissions, clash mode, connections, NAT test and config viewer.
class ToolsPage extends StatefulWidget {
  const ToolsPage({super.key});

  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> {
  static const _memoryLimits = [0, 50, 100, 200, 300, 500, 1024];

  final _singBox = SingBox.instance;
  SingBoxSettings _settings = const SingBoxSettings();
  bool? _vpnPermission;
  bool? _notificationPermission;
  SingBoxSystemProxyStatus _systemProxy = SingBoxSystemProxyStatus.unavailable;
  SingBoxStunResult? _stun;
  bool _stunRunning = false;
  StreamSubscription<SingBoxConnectionState>? _stateSub;
  StreamSubscription<SingBoxDnsQuery>? _dnsSub;
  final List<SingBoxDnsQuery> _dnsQueries = [];
  List<SingBoxPoolSlot> _pool = const [];
  List<SingBoxRuleSnapshot> _rules = const [];

  @override
  void initState() {
    super.initState();
    _reload();
    _stateSub = _singBox.watchConnectionState().listen((state) {
      if (state.status == SingBoxConnectionStatus.connected) {
        _reloadObservability();
      }
    });
    if (_singBox.core == SingBoxCore.lx) {
      _dnsSub = SingBoxExtended.instance.watchDnsQueries().listen((query) {
        if (!mounted) return;
        setState(() {
          _dnsQueries.insert(0, query);
          if (_dnsQueries.length > 5) _dnsQueries.removeLast();
        });
      });
      _reloadObservability();
    }
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _dnsSub?.cancel();
    super.dispose();
  }

  Future<void> _reloadObservability() async {
    if (_singBox.core != SingBoxCore.lx || !_singBox.isConnected) return;
    try {
      final pool = await SingBoxExtended.instance.getPool(
        SingBoxConfigBuilder.autoTag,
      );
      final rules = await SingBoxExtended.instance.getRules();
      if (!mounted) return;
      setState(() {
        _pool = pool;
        _rules = rules;
      });
    } on SingBoxException {
      // The tunnel stopped while the queries were in flight.
    }
  }

  Future<void> _reload() async {
    final settings = await _singBox.getSettings();
    final vpn = await _singBox.hasVpnPermission();
    final notifications = await _singBox.hasNotificationPermission();
    final systemProxy = await _singBox.getSystemProxyStatus();
    await _reloadObservability();
    if (!mounted) return;
    setState(() {
      _systemProxy = systemProxy;
      _settings = settings;
      _vpnPermission = vpn;
      _notificationPermission = notifications;
    });
  }

  Future<void> _set(String key, Object value) async {
    await _singBox.updateSetting(key, value);
    await _reload();
  }

  Future<void> _runStun() async {
    setState(() {
      _stun = null;
      _stunRunning = true;
    });
    try {
      await for (final result in _singBox.runStunTest()) {
        if (mounted) setState(() => _stun = result);
      }
    } on SingBoxException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _stunRunning = false);
    }
  }

  Future<void> _showConfig() async {
    final config = await _singBox.getLastConfig();
    if (!mounted) return;
    var text = config ?? 'No configuration yet';
    if (config != null) {
      try {
        text = await _singBox.formatConfig(config);
      } on SingBoxException {
        // Show the raw config.
      }
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Generated config'),
            content: SingleChildScrollView(
              child: SelectableText(
                text,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final connected = _singBox.isConnected;
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const SectionHeader('Settings'),
          SwitchListTile(
            title: const Text('Connect on app start'),
            value: _settings.autoConnectOnStart,
            onChanged: (v) => _set(SingBoxSettings.keyAutoConnectOnStart, v),
          ),
          SwitchListTile(
            title: const Text('Auto reconnect'),
            subtitle: Text(
              Platform.isIOS ? 'VPN On Demand' : 'Restart by the system',
            ),
            value: _settings.autoReconnectOnDisconnect,
            onChanged:
                (v) => _set(SingBoxSettings.keyAutoReconnectOnDisconnect, v),
          ),
          if (Platform.isAndroid) ...[
            SwitchListTile(
              title: const Text('Start on boot'),
              value: _settings.startOnBoot,
              onChanged: (v) => _set(SingBoxSettings.keyStartOnBoot, v),
            ),
            SwitchListTile(
              title: const Text('Allow bypass'),
              subtitle: const Text(
                'Apps may leave the VPN; applied on connect',
              ),
              value: _settings.allowBypass,
              onChanged: (v) => _set(SingBoxSettings.keyAllowBypass, v),
            ),
            SwitchListTile(
              title: const Text('Quick Settings tile'),
              value: _settings.quickSettingsTile,
              onChanged: (v) => _set(SingBoxSettings.keyQuickSettingsTile, v),
            ),
            ListTile(
              leading: const Icon(Icons.add_to_home_screen),
              title: const Text('Add tile to Quick Settings'),
              onTap: () async {
                final result = await _singBox.requestAddQuickSettingsTile();
                if (context.mounted) showMessage(context, result.name);
                await _reload();
              },
            ),
          ],
          SwitchListTile(
            title: const Text('Kill switch'),
            subtitle: Text(
              Platform.isIOS
                  ? 'Include all networks'
                  : 'Enable "Block connections without VPN" in system settings',
            ),
            value: _settings.killSwitch,
            onChanged: (v) async {
              await _set(SingBoxSettings.keyKillSwitch, v);
              if (v && Platform.isAndroid) await _singBox.openVpnSettings();
            },
          ),
          const SectionHeader('Memory limit (applied on connect)'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<SingBoxOomKiller>(
              segments: const [
                ButtonSegment(
                  value: SingBoxOomKiller.platformDefault,
                  label: Text('Default'),
                ),
                ButtonSegment(value: SingBoxOomKiller.off, label: Text('Off')),
                ButtonSegment(
                  value: SingBoxOomKiller.reportOnly,
                  label: Text('Report'),
                ),
                ButtonSegment(
                  value: SingBoxOomKiller.enabled,
                  label: Text('On'),
                ),
              ],
              selected: {_settings.oomKiller},
              onSelectionChanged:
                  (s) => _set(SingBoxSettings.keyOomKiller, s.first),
            ),
          ),
          ListTile(
            title: const Text('Memory limit'),
            subtitle: Text(
              _settings.memoryLimitMb == 0
                  ? 'Platform default'
                  : '${_settings.memoryLimitMb} MiB',
            ),
            trailing: DropdownButton<int>(
              value:
                  _memoryLimits.contains(_settings.memoryLimitMb)
                      ? _settings.memoryLimitMb
                      : 0,
              items: [
                for (final mb in _memoryLimits)
                  DropdownMenuItem(
                    value: mb,
                    child: Text(mb == 0 ? 'Default' : '$mb MiB'),
                  ),
              ],
              onChanged: (mb) {
                if (mb != null) _set(SingBoxSettings.keyMemoryLimitMb, mb);
              },
            ),
          ),
          const SectionHeader('Local proxy'),
          SwitchListTile(
            title: const Text('HTTP/SOCKS5 proxy on 127.0.0.1:2080'),
            subtitle: const Text('Set as the system proxy; applied on connect'),
            value: _singBox.configOptions.localProxy != null,
            onChanged:
                (v) => setState(() {
                  // Through the map: copyWith cannot reset localProxy to null.
                  final options =
                      _singBox.configOptions.toMap()..remove('localProxy');
                  _singBox.configOptions = SingBoxConfigOptions.fromMap({
                    ...options,
                    if (v)
                      'localProxy':
                          const SingBoxLocalProxy(systemProxy: true).toMap(),
                  });
                }),
          ),
          if (Platform.isAndroid)
            SwitchListTile(
              title: const Text('Proxy-only mode (no VPN)'),
              subtitle: const Text('Only the local proxy; applied on connect'),
              value:
                  _singBox.configOptions.inboundMode ==
                  SingBoxInboundMode.proxyOnly,
              onChanged:
                  (v) => setState(() {
                    _singBox.configOptions = _singBox.configOptions.copyWith(
                      inboundMode:
                          v
                              ? SingBoxInboundMode.proxyOnly
                              : SingBoxInboundMode.tun,
                    );
                  }),
            ),
          if (connected)
            SwitchListTile(
              title: const Text('System proxy'),
              subtitle: Text(
                _systemProxy.available
                    ? 'Toggles the proxy without changing the config'
                    : 'Not available in this configuration',
              ),
              value: _systemProxy.enabled,
              onChanged:
                  _systemProxy.available
                      ? (v) async {
                        try {
                          await _singBox.setSystemProxyEnabled(v);
                        } on SingBoxException catch (e) {
                          if (context.mounted) {
                            showMessage(context, e.message, error: true);
                          }
                        }
                        await _reload();
                      }
                      : null,
            ),
          const SectionHeader('Permissions'),
          ListTile(
            leading: const Icon(Icons.vpn_key_outlined),
            title: const Text('VPN permission'),
            subtitle: Text('${_vpnPermission ?? '…'}'),
            trailing: TextButton(
              onPressed: () async {
                await _singBox.requestVpnPermission();
                await _reload();
              },
              child: const Text('Request'),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notifications'),
            subtitle: Text('${_notificationPermission ?? '…'}'),
            trailing: TextButton(
              onPressed: () async {
                await _singBox.requestNotificationPermission();
                await _reload();
              },
              child: const Text('Request'),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('System VPN settings'),
            onTap: _singBox.openVpnSettings,
          ),
          if (connected) ...[
            const SectionHeader('Routing mode'),
            StreamBuilder<SingBoxClashMode>(
              stream: _singBox.watchClashMode(),
              builder: (context, snapshot) {
                final mode = snapshot.data ?? SingBoxClashMode.none;
                if (!mode.isAvailable) {
                  return const ListTile(title: Text('Not available'));
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SegmentedButton<String>(
                    segments: [
                      for (final m in mode.modes)
                        ButtonSegment(value: m, label: Text(m)),
                    ],
                    selected: {mode.current},
                    onSelectionChanged: (s) => _singBox.setClashMode(s.first),
                  ),
                );
              },
            ),
            SectionHeader(
              'NAT / UDP test (STUN)',
              trailing: IconButton(
                icon: const Icon(Icons.play_arrow),
                onPressed: _stunRunning ? null : _runStun,
              ),
            ),
            ListTile(
              title: Text(_stun?.externalAddress ?? 'Not tested'),
              subtitle: Text(
                _stun == null
                    ? ''
                    : 'Mapping: ${_stun!.natMapping.name}, '
                        'filtering: ${_stun!.natFiltering.name}, '
                        'latency: ${_stun!.latency?.inMilliseconds ?? '-'} ms',
              ),
            ),
            const _ConnectionsSection(),
            if (_singBox.core == SingBoxCore.lx) ...[
              const SectionHeader('sing-box-lx observability'),
              ListTile(
                title: Text(
                  _pool.isEmpty
                      ? 'Round-robin pool of "auto": empty (not round-robin)'
                      : 'Round-robin pool: '
                          '${_pool.map((s) => '${s.tag} (${s.delay} ms)').join(', ')}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _reloadObservability,
                ),
              ),
              ListTile(
                title: Text(
                  '${_rules.length} rules '
                  '(${_rules.where((r) => r.isDns).length} DNS)',
                ),
              ),
              if (_dnsQueries.isEmpty)
                const ListTile(title: Text('No DNS queries yet'))
              else
                for (final query in _dnsQueries)
                  ListTile(
                    dense: true,
                    leading: Icon(
                      query.failed ? Icons.error_outline : Icons.dns_outlined,
                    ),
                    title: Text(query.domain),
                    subtitle: Text(
                      query.failed
                          ? 'failed: ${query.error}'
                          : '${query.dnsServer} · '
                              '${query.answers.map((a) => a.rData).join(', ')}',
                    ),
                  ),
            ],
          ],
          const SectionHeader('Debug'),
          ListTile(
            leading: const Icon(Icons.data_object),
            title: const Text('Show generated config'),
            onTap: _showConfig,
          ),
          FutureBuilder<String>(
            future: _singBox.getSingBoxVersion(),
            builder:
                (context, snapshot) => ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('sing-box core'),
                  subtitle: Text(snapshot.data ?? '…'),
                ),
          ),
        ],
      ),
    );
  }
}

class _ConnectionsSection extends StatelessWidget {
  const _ConnectionsSection();

  @override
  Widget build(BuildContext context) {
    final singBox = SingBox.instance;
    return StreamBuilder<List<SingBoxConnection>>(
      stream: singBox.watchConnections(),
      builder: (context, snapshot) {
        final active =
            (snapshot.data ?? const [])
                .where((c) => c.isActive)
                .take(50)
                .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              'Active connections (${active.length})',
              trailing: IconButton(
                tooltip: 'Close all',
                icon: const Icon(Icons.clear_all),
                onPressed: singBox.closeAllConnections,
              ),
            ),
            for (final c in active)
              ListTile(
                dense: true,
                title: Text(
                  '${c.network.toUpperCase()} ${c.displayDestination}',
                ),
                subtitle: Text(
                  '${c.outbound} · ${c.rule}'
                  '${c.processName == null ? '' : ' · ${c.processName}'}\n'
                  '↓ ${formatBytes(c.downloadTotal)}  ↑ ${formatBytes(c.uploadTotal)}',
                ),
                isThreeLine: true,
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => singBox.closeConnection(c.id),
                ),
              ),
          ],
        );
      },
    );
  }
}
