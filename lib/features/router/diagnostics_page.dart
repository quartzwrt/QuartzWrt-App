// 诊断中心（设计草稿 §13.3）：一键体检 + 结构化摘要 + 原始输出 + 常用工具。
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/config.dart';
import '../../api/diagnostics.dart';
import '../../core/theme.dart';
import '../../format.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import 'diagnostics_parse.dart';
import 'wireless_model.dart';

enum _Diag { overview, ping, traceroute, nslookup }

class _Check {
  const _Check({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    this.onTap,
  });

  final String id;
  final DotKind kind;
  final String title;
  final String detail;
  final VoidCallback? onTap;
}

class DiagnosticsPage extends ConsumerStatefulWidget {
  const DiagnosticsPage({super.key});

  @override
  ConsumerState<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends ConsumerState<DiagnosticsPage> {
  _Diag _tab = _Diag.overview;
  late final TextEditingController _host;
  bool _busy = false;
  String _error = '';
  DiagnosticsResult? _result;

  bool _healthBusy = false;
  String _healthError = '';
  List<_Check> _checks = const [];
  String _rawReport = '';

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

  String _pingDetail(AppL10n l10n, PingSummary? p, String host) {
    if (p == null) return l10n.diagnosticsEmpty;
    final avg = p.avgMs == null
        ? '—'
        : (p.avgMs! < 1 ? '<1' : p.avgMs!.toStringAsFixed(0));
    final loss = p.lossPct.toStringAsFixed(0);
    return l10n.diagnosticsPingDetail(host, avg, loss);
  }

  Future<void> _runHealth() async {
    final l10n = AppL10n.of(context);
    final client = ref.read(diagnosticsClientProvider);
    if (client == null) {
      setState(
        () =>
            _healthError = l10n.actionFailed('diagnostics client unavailable'),
      );
      return;
    }
    final router = ref.read(activeRouterProvider);
    final gw = (router?.host ?? '').trim().isEmpty
        ? '192.168.1.1'
        : router!.host.trim();
    setState(() {
      _healthBusy = true;
      _healthError = '';
      _checks = const [];
      _rawReport = '';
    });
    final checks = <_Check>[];
    final raw = <String>[];

    final gwRes = await client.ping(gw, count: 3);
    raw.add('> ping $gw\n${gwRes.output.trim()}');
    final gp = parsePingSummary(gwRes.output);
    checks.add(
      _Check(
        id: 'gateway',
        kind: gp != null && gp.reachable && gp.lossPct == 0
            ? DotKind.ok
            : (gp != null && gp.reachable ? DotKind.warn : DotKind.err),
        title: l10n.diagnosticsCheckGateway,
        detail: _pingDetail(l10n, gp, gw),
      ),
    );

    final dnsRes = await client.nslookup('www.qq.com', server: '223.5.5.5');
    raw.add('> nslookup www.qq.com (223.5.5.5)\n${dnsRes.output.trim()}');
    final dnsOk = nslookupResolved(dnsRes.output);
    checks.add(
      _Check(
        id: 'dns',
        kind: dnsOk ? DotKind.ok : DotKind.warn,
        title: l10n.diagnosticsCheckDns,
        detail: dnsOk
            ? l10n.diagnosticsDnsOk('${dnsRes.elapsedMs}')
            : l10n.diagnosticsDnsFailed,
      ),
    );

    final v4Res = await client.ping('1.1.1.1', count: 3);
    raw.add('> ping 1.1.1.1\n${v4Res.output.trim()}');
    final v4 = parsePingSummary(v4Res.output);
    final v4Kind = v4 != null && v4.reachable && v4.lossPct == 0
        ? ((v4.avgMs ?? 0) > 150 ? DotKind.warn : DotKind.ok)
        : (v4 != null && v4.reachable ? DotKind.warn : DotKind.err);
    checks.add(
      _Check(
        id: 'v4',
        kind: v4Kind,
        title: l10n.diagnosticsCheckV4,
        detail: _pingDetail(l10n, v4, '1.1.1.1'),
      ),
    );

    final v6Res = await client.ping('2400:3200::1', count: 2);
    raw.add('> ping 2400:3200::1\n${v6Res.output.trim()}');
    final v6 = parsePingSummary(v6Res.output);
    final v6Ok = v6 != null && v6.reachable && v6.lossPct < 100;
    checks.add(
      _Check(
        id: 'v6',
        kind: v6Ok ? DotKind.ok : DotKind.warn,
        title: l10n.diagnosticsCheckV6,
        detail: v6Ok
            ? _pingDetail(l10n, v6, '2400:3200::1')
            : l10n.diagnosticsV6Unreachable,
      ),
    );

    final cfg = ref.read(configClientProvider);
    if (cfg != null) {
      final wr = await cfg.read('wireless');
      if (wr.ok) {
        final secs = <String, Map<String, dynamic>>{};
        for (final e in wr.map.entries) {
          final v = e.value;
          if (v is Map<String, dynamic>) secs[e.key] = v;
        }
        final radios = parseWifiConfig(secs);
        final conflicts = findWifiConflicts(radios);
        if (conflicts.isEmpty) {
          checks.add(
            _Check(
              id: 'wifi',
              kind: DotKind.ok,
              title: l10n.diagnosticsCheckWifi,
              detail: l10n.diagnosticsWifiOk(radios.length),
            ),
          );
        } else {
          final detail = conflicts
              .map((c) => '${c.a}/${c.b} ch ${c.channel}')
              .join(', ');
          checks.add(
            _Check(
              id: 'wifi',
              kind: DotKind.warn,
              title: l10n.diagnosticsCheckWifi,
              detail: l10n.diagnosticsWifiConflictDetail(detail),
              onTap: () => context.push('/router/wireless'),
            ),
          );
        }
      } else {
        checks.add(
          _Check(
            id: 'wifi',
            kind: DotKind.off,
            title: l10n.diagnosticsCheckWifi,
            detail: l10n.diagnosticsWifiUnavailable,
          ),
        );
      }
    }

    final sys =
        ref.read(snapshotProvider).data?.system ?? const <String, dynamic>{};
    if (sys.isEmpty) {
      checks.add(
        _Check(
          id: 'system',
          kind: DotKind.off,
          title: l10n.diagnosticsCheckSystem,
          detail: l10n.diagnosticsSystemUnavailable,
        ),
      );
    } else {
      final load =
          (sys['load'] as List?)?.whereType<num>().toList() ?? const <num>[];
      final memMap = sys['mem'];
      final memPct = memMap is Map
          ? ((memMap['pct'] as num?) ?? 0).toDouble()
          : 0.0;
      final temp = sys['temp_c'] as num?;
      final root = sys['rootfs'];
      final total = root is Map ? ((root['total'] as num?) ?? 0) : 0;
      final used = root is Map ? ((root['used'] as num?) ?? 0) : 0;
      final free = total > used ? total - used : 0;
      final loadText = load.length >= 3
          ? load.take(3).map((v) => v.toStringAsFixed(2)).join('/')
          : '—';
      final tempText = temp == null ? '—' : formatTemp(temp);
      final storageText = total > 0 ? formatBytes(free) : '—';
      final kind = memPct >= 90 || (temp != null && temp > 80)
          ? DotKind.warn
          : DotKind.ok;
      checks.add(
        _Check(
          id: 'system',
          kind: kind,
          title: l10n.diagnosticsCheckSystem,
          detail: l10n.diagnosticsSystemDetail(
            loadText,
            memPct.toStringAsFixed(0),
            tempText,
            storageText,
          ),
        ),
      );
    }

    if (!mounted) return;
    setState(() {
      _healthBusy = false;
      _checks = checks;
      _rawReport = raw.join('\n\n');
    });
  }

  Future<void> _copyReport() async {
    final l10n = AppL10n.of(context);
    final lines = <String>[
      'QuartzWrt Diagnostics',
      for (final c in _checks)
        '[${switch (c.kind) {
          DotKind.ok => l10n.diagnosticsStatusOk,
          DotKind.warn => l10n.diagnosticsStatusWarn,
          DotKind.err => l10n.diagnosticsStatusErr,
          _ => '—',
        }}] ${c.title}: ${c.detail}',
      if (_rawReport.isNotEmpty) ...['', _rawReport],
    ];
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (!mounted) return;
    showQzToast(context, l10n.diagnosticsReportCopied, kind: QzToastKind.ok);
  }

  void _showRaw() {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    showQzSheet<void>(
      context,
      builder: (ctx) => ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 560),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.diagnosticsRawOutput,
                  textAlign: TextAlign.center,
                  style: QuartzType.heroTitle.copyWith(color: t.text),
                ),
                const SizedBox(height: 8),
                if (_rawReport.isEmpty)
                  Text(
                    l10n.diagnosticsNoRaw,
                    style: QuartzType.caption.copyWith(color: t.muted),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: t.well,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: t.border),
                    ),
                    child: SelectableText(
                      _rawReport,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        height: 1.45,
                        color: t.text,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                QzButton(
                  label: l10n.close,
                  kind: QzButtonKind.plain,
                  expand: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
        _Diag.ping || _Diag.overview => await client.ping(host),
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
                _Diag.overview => l10n.diagnosticsCheckup,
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
          if (_tab == _Diag.overview)
            Expanded(child: _healthView(l10n, t))
          else ...[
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
                    label: _busy
                        ? l10n.diagnosticsRunning
                        : l10n.diagnosticsRun,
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
            Expanded(child: _toolResult(l10n, t)),
          ],
        ],
      ),
    );
  }

  Widget _healthView(AppL10n l10n, QuartzTokens t) {
    final attention = _checks
        .where((c) => c.kind == DotKind.warn || c.kind == DotKind.err)
        .length;
    final hasErr = _checks.any((c) => c.kind == DotKind.err);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        QuartzCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.diagnosticsHealthHint,
                style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
              ),
              const SizedBox(height: 10),
              QzButton(
                label: _healthBusy
                    ? l10n.diagnosticsHealthRunning
                    : (_checks.isEmpty
                          ? l10n.diagnosticsHealthStart
                          : l10n.diagnosticsHealthRerun),
                expand: true,
                onPressed: _healthBusy ? null : _runHealth,
              ),
            ],
          ),
        ),
        if (_healthError.isNotEmpty)
          InfoBanner(
            title: l10n.actionFailed(_healthError),
            body: l10n.diagnosticsHostHint,
          ),
        if (_healthBusy)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: QzSpinner(size: 22)),
          ),
        if (_checks.isNotEmpty) ...[
          QuartzCard(
            child: Row(
              children: [
                StatusDot(
                  hasErr
                      ? DotKind.err
                      : (attention > 0 ? DotKind.warn : DotKind.ok),
                  margin: const EdgeInsets.only(right: 10),
                ),
                Expanded(
                  child: Text(
                    attention == 0
                        ? l10n.diagnosticsHealthOk
                        : l10n.diagnosticsHealthAttention(attention),
                    style: QuartzType.bodyStrong.copyWith(
                      color: t.text,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
          QuartzCard(
            title: l10n.diagnosticsHealthResult,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              children: [
                for (final (i, c) in _checks.indexed)
                  QzListRow(
                    first: i == 0,
                    leading: StatusDot(
                      c.kind,
                      margin: const EdgeInsets.only(right: 10),
                    ),
                    title: c.title,
                    subtitle: c.detail,
                    showChevron: c.onTap != null,
                    onTap: c.onTap,
                    trailing: QzChip(
                      switch (c.kind) {
                        DotKind.ok => l10n.diagnosticsStatusOk,
                        DotKind.warn => l10n.diagnosticsStatusWarn,
                        DotKind.err => l10n.diagnosticsStatusErr,
                        DotKind.off => '—',
                      },
                      kind: switch (c.kind) {
                        DotKind.ok => QzChipKind.native,
                        DotKind.warn => QzChipKind.warn,
                        DotKind.err => QzChipKind.danger,
                        DotKind.off => QzChipKind.muted,
                      },
                    ),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: QzButton(
                  label: l10n.diagnosticsCopyReport,
                  kind: QzButtonKind.plain,
                  expand: true,
                  onPressed: _copyReport,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: QzButton(
                  label: l10n.diagnosticsRawOutput,
                  kind: QzButtonKind.ghost,
                  expand: true,
                  onPressed: _showRaw,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _toolResult(AppL10n l10n, QuartzTokens t) {
    final r = _result;
    if (r == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          l10n.diagnosticsEmpty,
          textAlign: TextAlign.center,
          style: QuartzType.caption.copyWith(color: t.faint),
        ),
      );
    }
    return SingleChildScrollView(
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
    );
  }
}
