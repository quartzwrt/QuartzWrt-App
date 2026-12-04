// M4 无线信道扫描（app-api wifi.scan；仅用户点按触发）。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/wifi.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/quartz.dart';

class WifiScanPage extends ConsumerStatefulWidget {
  const WifiScanPage({super.key});

  @override
  ConsumerState<WifiScanPage> createState() => _WifiScanPageState();
}

class _WifiScanPageState extends ConsumerState<WifiScanPage> {
  bool _busy = false;
  String _error = '';
  WifiScanResult? _result;

  Future<void> _scan() async {
    final l10n = AppL10n.of(context);
    final client = ref.read(wifiClientProvider);
    if (client == null) {
      setState(() => _error = l10n.wifiScanError);
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final r = await client.scan();
      if (!mounted) return;
      setState(() => _result = r);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = l10n.wifiScanError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _band(AppL10n l10n, WifiCell c) {
    // iwinfo 的 band 枚举与信道不总一致；优先按中心频率判定。
    if (c.mhz > 0) {
      if (c.mhz < 3000) return l10n.wifiBand24;
      if (c.mhz < 5925) return l10n.wifiBand5;
      return l10n.wifiBand6;
    }
    return switch (c.band) {
      1 => l10n.wifiBand5,
      2 => l10n.wifiBand24,
      4 || 6 => l10n.wifiBand6,
      _ => '—',
    };
  }

  String _security(AppL10n l10n, WifiCell c) {
    if (!c.securityEnabled) return l10n.wifiOpen;
    final auth = c.auth.isEmpty
        ? 'WPA'
        : c.auth.map((e) => e.toUpperCase()).join('/');
    return auth;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final cells = _result?.cells ?? const <WifiCell>[];
    return Scaffold(
      appBar: QzAppBar(
        title: Text(
          l10n.wifiScanTitle,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: InfoBanner(
              title: l10n.wifiScanEntry,
              body: l10n.wifiScanHint,
              kind: DotKind.warn,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: QzButton(
              label: _busy ? l10n.wifiScanRunning : l10n.wifiScanRun,
              expand: true,
              onPressed: _busy ? null : _scan,
            ),
          ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: InfoBanner(
                title: l10n.wifiScanError,
                body: l10n.wifiScanHint,
              ),
            ),
          Expanded(
            child: cells.isEmpty
                ? Center(
                    child: Text(
                      _busy ? l10n.wifiScanRunning : l10n.wifiScanEmpty,
                      style: QuartzType.caption.copyWith(color: t.faint),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    children: [
                      QzListGroup(
                        children: [
                          for (final (i, c) in cells.indexed)
                            QzListRow(
                              first: i == 0,
                              compact: true,
                              title: c.ssid.isEmpty ? l10n.wifiHidden : c.ssid,
                              subtitle: [
                                _band(l10n, c),
                                'ch ${c.channel}',
                                if (c.widthMhz > 0) '${c.widthMhz} MHz',
                                _security(l10n, c),
                              ].join(' · '),
                              trailing: Text(
                                '${c.signal} dBm',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: c.signal >= -60
                                      ? t.ok
                                      : (c.signal >= -75 ? t.warn : t.err),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
