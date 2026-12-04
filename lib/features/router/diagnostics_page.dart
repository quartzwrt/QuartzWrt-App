// M3 网络诊断：Ping / Traceroute / Nslookup（app-api diagnostics.*）。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/diagnostics.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';

enum _Diag { ping, traceroute, nslookup }

class DiagnosticsPage extends ConsumerStatefulWidget {
  const DiagnosticsPage({super.key});

  @override
  ConsumerState<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends ConsumerState<DiagnosticsPage> {
  _Diag _tab = _Diag.ping;
  late final TextEditingController _host;
  bool _busy = false;
  String _error = '';
  DiagnosticsResult? _result;

  @override
  void initState() {
    super.initState();
    _host = TextEditingController(
      text: ref.read(activeRouterProvider)?.host ?? '192.168.1.1',
    );
  }

  @override
  void dispose() {
    _host.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final l10n = AppL10n.of(context);
    final client = ref.read(diagnosticsClientProvider);
    if (client == null) {
      setState(() => _error = 'diagnostics client unavailable');
      return;
    }
    final host = _host.text.trim();
    if (host.isEmpty) {
      setState(() => _error = l10n.diagnosticsHostHint);
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
      _result = null;
    });
    try {
      final r = switch (_tab) {
        _Diag.ping => await client.ping(host),
        _Diag.traceroute => await client.traceroute(host),
        _Diag.nslookup => await client.nslookup(host),
      };
      if (!mounted) return;
      setState(() => _result = r);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted && _error.isEmpty && _result?.output.isEmpty == true) {
      setState(() => _error = l10n.diagnosticsEmpty);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final r = _result;
    return Scaffold(
      appBar: QzAppBar(
        title: Text(
          l10n.networkDiagnostics,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: QzTabs<_Diag>(
              values: _Diag.values,
              selected: _tab,
              labelOf: (v) => switch (v) {
                _Diag.ping => l10n.diagnosticsPing,
                _Diag.traceroute => l10n.diagnosticsTraceroute,
                _Diag.nslookup => l10n.diagnosticsNslookup,
              },
              onChanged: (v) => setState(() {
                _tab = v;
                _result = null;
                _error = '';
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                QzField(
                  controller: _host,
                  label: l10n.diagnosticsHost,
                  hint: l10n.diagnosticsHostHint,
                  enabled: !_busy,
                ),
                const SizedBox(height: 10),
                QzButton(
                  label: _busy ? l10n.diagnosticsRunning : l10n.diagnosticsRun,
                  expand: true,
                  onPressed: _busy ? null : _run,
                ),
              ],
            ),
          ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: InfoBanner(
                title: l10n.actionFailed(_error),
                body: l10n.diagnosticsHostHint,
              ),
            ),
          Expanded(
            child: r == null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.diagnosticsEmpty,
                      textAlign: TextAlign.center,
                      style: QuartzType.caption.copyWith(color: t.faint),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: QuartzCard(
                      title: l10n.diagnosticsOutput,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.diagnosticsExit(r.exitCode, r.elapsedMs),
                            style: QuartzType.caption.copyWith(color: t.faint),
                          ),
                          if (r.truncated)
                            Text(
                              l10n.diagnosticsTruncated,
                              style: QuartzType.caption.copyWith(color: t.warn),
                            ),
                          const SizedBox(height: 6),
                          SelectableText(
                            r.output,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11.5,
                              height: 1.45,
                              color: t.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
