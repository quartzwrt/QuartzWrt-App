// WAN / 5G 质量监测（设计草稿 §13.3）：本地采样延迟/抖动/丢包 + 24h 颜色条 + 异常事件。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/diagnostics.dart';
import '../../api/models.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import '../cellular/cellular_display.dart';
import 'diagnostics_parse.dart';
import 'wan_quality.dart';

class WanQualityPage extends ConsumerStatefulWidget {
  const WanQualityPage({super.key});

  @override
  ConsumerState<WanQualityPage> createState() => _WanQualityPageState();
}

class _WanQualityPageState extends ConsumerState<WanQualityPage> {
  bool _loading = true;
  bool _busy = false;
  bool _bbBusy = false;
  String _error = '';
  BufferbloatResult? _bb;
  String _bbError = '';
  List<QualitySample> _samples = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  SharedPreferences? _prefs() {
    try {
      return ref.read(prefsProvider);
    } catch (_) {
      return null;
    }
  }

  WanQualityStore? _store() {
    final p = _prefs();
    return p == null ? null : WanQualityStore(p);
  }

  String get _routerId => ref.read(activeRouterProvider)?.id ?? 'default';

  Future<void> _load() async {
    final samples = _store()?.read(_routerId) ?? const <QualitySample>[];
    if (!mounted) return;
    setState(() {
      _loading = false;
      _samples = samples;
    });
  }

  Future<void> _runCheck() async {
    if (_busy) return;
    final l10n = AppL10n.of(context);
    final client = ref.read(diagnosticsClientProvider);
    if (client == null) {
      setState(() => _error = 'diagnostics client unavailable');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    final router = ref.read(activeRouterProvider);
    final gw = (router?.host ?? '').trim().isEmpty
        ? '192.168.1.1'
        : router!.host.trim();
    try {
      final gwRes = await client.ping(gw, count: 3);
      final gwP = parsePingSummary(gwRes.output);
      PingSummary? pub;
      for (final target in const ['223.5.5.5', '1.1.1.1']) {
        final r = await client.ping(target, count: 3);
        final p = parsePingSummary(r.output);
        if (p != null && p.reachable) {
          pub = p;
          break;
        }
      }
      final ok = pub != null && pub.reachable && (gwP?.reachable ?? true);
      final sample = QualitySample(
        ts: DateTime.now().millisecondsSinceEpoch,
        gatewayMs: gwP?.avgMs ?? 0,
        latencyMs: pub?.avgMs ?? 0,
        jitterMs: pub?.jitterMs ?? 0,
        lossPct: pub?.lossPct ?? 100,
        ok: ok,
      );
      final store = _store();
      var updated = [..._samples, sample];
      if (store != null) updated = await store.append(_routerId, sample);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _samples = updated;
      });
      ref.read(snapshotProvider.notifier).refreshNow();
      showQzToast(
        context,
        ok
            ? l10n.wanQualityResult(
                sample.latencyMs.toStringAsFixed(0),
                sample.lossPct.toStringAsFixed(0),
              )
            : l10n.wanQualityEventOffline,
        kind: ok ? QzToastKind.ok : QzToastKind.warn,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _clear() async {
    final store = _store();
    if (store != null) await store.clear(_routerId);
    if (!mounted) return;
    setState(() => _samples = const []);
    showQzToast(
      context,
      AppL10n.of(context).wanQualityCleared,
      kind: QzToastKind.ok,
    );
  }

  Future<void> _runBufferbloat() async {
    if (_bbBusy) return;
    final l10n = AppL10n.of(context);
    final client = ref.read(diagnosticsClientProvider);
    if (client == null) {
      setState(() => _bbError = 'diagnostics client unavailable');
      return;
    }
    setState(() {
      _bbBusy = true;
      _bbError = '';
    });
    try {
      final r = await client.bufferbloat();
      if (!mounted) return;
      setState(() {
        _bbBusy = false;
        _bb = r;
        if (!r.ok) {
          _bbError = r.error.isEmpty ? l10n.bbError : r.error;
        }
      });
      if (r.ok) {
        showQzToast(
          context,
          '${l10n.bbWorst} ${r.worstGrade}',
          kind: r.suggestSqm ? QzToastKind.warn : QzToastKind.ok,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _bbBusy = false;
        _bbError = e.toString();
      });
    }
  }

  Future<void> _openSqm() async {
    final router = ref.read(activeRouterProvider);
    final host = (router?.host ?? '').trim().isEmpty
        ? '192.168.1.1'
        : router!.host.trim();
    final port = router?.port ?? 443;
    final uri = Uri.tryParse(
      'https://$host:$port/cgi-bin/luci/admin/network/sqm',
    );
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  QzChipKind _gradeChip(String g) {
    if (g == 'A+' || g == 'A' || g == 'B') return QzChipKind.native;
    if (g == 'C' || g == 'D') return QzChipKind.warn;
    return QzChipKind.danger;
  }

  String _levelText(AppL10n l10n, QualityLevel l) => switch (l) {
    QualityLevel.good => l10n.wanQualityLevelGood,
    QualityLevel.fair => l10n.wanQualityLevelFair,
    QualityLevel.poor => l10n.wanQualityLevelPoor,
    QualityLevel.offline => l10n.wanQualityLevelOffline,
    QualityLevel.noData => l10n.wanQualityLevelNoData,
  };

  QzChipKind _levelChip(QualityLevel l) => switch (l) {
    QualityLevel.good => QzChipKind.native,
    QualityLevel.fair => QzChipKind.warn,
    QualityLevel.poor || QualityLevel.offline => QzChipKind.danger,
    QualityLevel.noData => QzChipKind.muted,
  };

  Color _levelColor(QuartzTokens t, QualityLevel l) => switch (l) {
    QualityLevel.good => t.ok,
    QualityLevel.fair => t.warn,
    QualityLevel.poor || QualityLevel.offline => t.err,
    QualityLevel.noData => t.borderStrong,
  };

  String _uplinkText(AppL10n l10n, Snapshot? snap) {
    if (snap == null) return '—';
    final kind = snap.uplinkKind;
    if (kind == UplinkKind.offline) return l10n.wanQualityLevelOffline;
    if (kind == UplinkKind.cellular) {
      final m = snap.cellular?.modems.firstOrNull;
      return [
        if (m != null && m.networkMode.isNotEmpty) m.networkMode else '5G',
        if (m != null) cellularOperatorText(l10n, m),
        if (m?.signal?.rsrp != null)
          '${m!.signal!.rsrp!.toStringAsFixed(0)} dBm',
      ].where((s) => s.isNotEmpty).join(' · ');
    }
    return l10n.networkOnline;
  }

  String _fmtMbps(double v) =>
      v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  Widget _bufferbloatCard(AppL10n l10n, QuartzTokens t) {
    final bb = _bb;
    return QuartzCard(
      title: l10n.bbTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.bbNote,
            style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
          ),
          const SizedBox(height: 8),
          if (_bbBusy)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const QzSpinner(size: 16, stroke: 2),
                  const SizedBox(width: 10),
                  Text(
                    l10n.bbRunning,
                    style: QuartzType.caption.copyWith(color: t.muted),
                  ),
                ],
              ),
            ),
          if (_bbError.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InfoBanner(
                title: l10n.bbError,
                body: _bbError,
                kind: DotKind.err,
              ),
            ),
          if (bb != null && bb.ok) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.bbWorst,
                    style: QuartzType.bodyStrong.copyWith(color: t.text),
                  ),
                ),
                QzChip(bb.worstGrade, kind: _gradeChip(bb.worstGrade)),
              ],
            ),
            const SizedBox(height: 4),
            Builder(
              builder: (context) {
                final downWorst = bb.downloadDeltaMs >= bb.uploadDeltaMs;
                final loaded = downWorst
                    ? bb.downloadLoadedMs
                    : bb.uploadLoadedMs;
                final delta = downWorst ? bb.downloadDeltaMs : bb.uploadDeltaMs;
                final idle = bb.idleMs.toStringAsFixed(0);
                final plain = downWorst
                    ? l10n.bbPlainDownload(
                        delta.toStringAsFixed(0),
                        idle,
                        loaded.toStringAsFixed(0),
                      )
                    : l10n.bbPlainUpload(
                        delta.toStringAsFixed(0),
                        idle,
                        loaded.toStringAsFixed(0),
                      );
                final impact = const ['A+', 'A', 'B'].contains(bb.worstGrade)
                    ? l10n.bbImpactGood
                    : (bb.worstGrade == 'F'
                          ? l10n.bbImpactPoor
                          : l10n.bbImpactFair);
                return Text(
                  '$plain\n$impact',
                  style: QuartzType.caption.copyWith(
                    color: t.muted,
                    height: 1.5,
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
            KvRow(
              l10n.bbIdle,
              '${bb.idleMs.toStringAsFixed(0)} ms',
              first: true,
            ),
            if (bb.downloadGrade.isNotEmpty)
              QzListRow(
                title: l10n.bbDownload,
                subtitle: l10n.bbLatencyDetail(
                  bb.downloadLoadedMs.toStringAsFixed(0),
                  bb.downloadDeltaMs.toStringAsFixed(0),
                  bb.downloadMbps.toStringAsFixed(1),
                ),
                showChevron: false,
                padding: const EdgeInsets.symmetric(vertical: 8),
                trailing: QzChip(
                  bb.downloadGrade,
                  kind: _gradeChip(bb.downloadGrade),
                ),
              ),
            if (bb.uploadGrade.isNotEmpty)
              QzListRow(
                title: l10n.bbUpload,
                subtitle: l10n.bbLatencyDetail(
                  bb.uploadLoadedMs.toStringAsFixed(0),
                  bb.uploadDeltaMs.toStringAsFixed(0),
                  bb.uploadMbps.toStringAsFixed(1),
                ),
                showChevron: false,
                padding: const EdgeInsets.symmetric(vertical: 8),
                trailing: QzChip(
                  bb.uploadGrade,
                  kind: _gradeChip(bb.uploadGrade),
                ),
              ),
            const SizedBox(height: 8),
            if (bb.suggestSqm) ...[
              InfoBanner(
                title: l10n.bbSuggestTitle,
                body: [
                  l10n.bbSuggestSqm,
                  if (bb.downloadMbps > 0 || bb.uploadMbps > 0)
                    l10n.bbSuggestSqmDetail(
                      _fmtMbps(bb.downloadMbps),
                      _fmtMbps(bb.downloadMbps * 0.85),
                      _fmtMbps(bb.uploadMbps),
                      _fmtMbps(bb.uploadMbps * 0.85),
                    ),
                ].join('\n'),
                kind: DotKind.warn,
              ),
              QzButton(
                label: l10n.bbOpenSqm,
                kind: QzButtonKind.plain,
                expand: true,
                onPressed: _openSqm,
              ),
            ] else
              Text(
                l10n.bbNoSqm,
                style: QuartzType.caption.copyWith(color: t.ok, height: 1.5),
              ),
            const SizedBox(height: 8),
          ],
          QzButton(
            label: _bbBusy ? l10n.bbRunning : l10n.bbRun,
            kind: QzButtonKind.plain,
            expand: true,
            onPressed: _bbBusy ? null : _runBufferbloat,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final snap = ref.watch(snapshotProvider).data;
    final buckets = qualityHourlyBuckets(_samples);
    final events = deriveQualityEvents(_samples);
    final latest = _samples.isEmpty ? null : _samples.last;
    final latestLevel = latest == null
        ? QualityLevel.noData
        : qualityLevel(
            ok: latest.ok,
            latencyMs: latest.latencyMs,
            lossPct: latest.lossPct,
          );

    return Scaffold(
      appBar: QzAppBar(
        titleText: l10n.wanQualityTitle,
        actions: [
          QzIconButton(
            icon: QzIcons.refresh,
            tooltip: l10n.refresh,
            onTap: _busy ? null : _runCheck,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: QzSpinner(size: 22))
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                QuartzCard(
                  title: l10n.wanQualityUplink,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _uplinkText(l10n, snap),
                        style: QuartzType.bodyStrong.copyWith(
                          color: t.text,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 10),
                      QzButton(
                        label: _busy
                            ? l10n.wanQualityRunning
                            : l10n.wanQualityRun,
                        expand: true,
                        onPressed: _busy ? null : _runCheck,
                      ),
                    ],
                  ),
                ),
                if (_error.isNotEmpty)
                  InfoBanner(
                    title: l10n.actionFailed(_error),
                    body: l10n.diagnosticsHostHint,
                    kind: DotKind.err,
                  ),
                if (latest != null)
                  QuartzCard(
                    title: l10n.wanQualityLast,
                    trailing: QzChip(
                      _levelText(l10n, latestLevel),
                      kind: _levelChip(latestLevel),
                    ),
                    child: Column(
                      children: [
                        KvRow(
                          l10n.wanQualityLatency,
                          '${latest.latencyMs.toStringAsFixed(0)} ms',
                          first: true,
                        ),
                        KvRow(
                          l10n.wanQualityJitter,
                          '${latest.jitterMs.toStringAsFixed(1)} ms',
                        ),
                        KvRow(
                          l10n.wanQualityLoss,
                          '${latest.lossPct.toStringAsFixed(0)}%',
                        ),
                        KvRow(
                          l10n.wanQualityGateway,
                          '${latest.gatewayMs.toStringAsFixed(0)} ms',
                        ),
                      ],
                    ),
                  ),
                QuartzCard(
                  title: l10n.wanQualityBarTitle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (buckets.every((b) => !b.hasData))
                        Text(
                          l10n.wanQualityNoSamples,
                          style: QuartzType.caption.copyWith(color: t.muted),
                        )
                      else
                        Row(
                          children: [
                            for (final b in buckets)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 1,
                                  ),
                                  child: Tooltip(
                                    message:
                                        '${b.hourStart.hour.toString().padLeft(2, '0')}:00 · ${_levelText(l10n, b.level)}'
                                        '${b.hasData ? ' · ${b.latencyMs.toStringAsFixed(0)} ms · ${b.lossPct.toStringAsFixed(0)}%' : ''}',
                                    child: Container(
                                      height: 26,
                                      decoration: BoxDecoration(
                                        color: _levelColor(t, b.level),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          for (final l in const [
                            QualityLevel.good,
                            QualityLevel.fair,
                            QualityLevel.poor,
                            QualityLevel.offline,
                            QualityLevel.noData,
                          ])
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusDot(switch (l) {
                                  QualityLevel.good => DotKind.ok,
                                  QualityLevel.fair => DotKind.warn,
                                  QualityLevel.poor ||
                                  QualityLevel.offline => DotKind.err,
                                  QualityLevel.noData => DotKind.off,
                                }, margin: const EdgeInsets.only(right: 4)),
                                Text(
                                  _levelText(l10n, l),
                                  style: QuartzType.caption.copyWith(
                                    color: t.muted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.wanQualityBarHint,
                        style: QuartzType.caption.copyWith(
                          color: t.faint,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                QuartzCard(
                  title: l10n.wanQualityEvents,
                  child: events.isEmpty
                      ? Text(
                          l10n.wanQualityNoEvents,
                          style: QuartzType.caption.copyWith(color: t.muted),
                        )
                      : Column(
                          children: [
                            for (final (i, e) in events.indexed)
                              QzListRow(
                                first: i == 0,
                                showChevron: false,
                                leading: StatusDot(
                                  e.kind == QualityEventKind.highLatency
                                      ? DotKind.warn
                                      : DotKind.err,
                                  margin: const EdgeInsets.only(right: 10),
                                ),
                                title: switch (e.kind) {
                                  QualityEventKind.offline =>
                                    l10n.wanQualityEventOffline,
                                  QualityEventKind.highLatency =>
                                    l10n.wanQualityEventHighLatency(
                                      e.value.toStringAsFixed(0),
                                    ),
                                  QualityEventKind.packetLoss =>
                                    l10n.wanQualityEventLoss(
                                      e.value.toStringAsFixed(0),
                                    ),
                                },
                                subtitle: () {
                                  final d = DateTime.fromMillisecondsSinceEpoch(
                                    e.ts,
                                  );
                                  return '${d.month}-${d.day.toString().padLeft(2, '0')} '
                                      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
                                }(),
                              ),
                          ],
                        ),
                ),
                _bufferbloatCard(l10n, t),
                Text(
                  l10n.wanQualityNote,
                  style: QuartzType.caption.copyWith(
                    color: t.faint,
                    height: 1.5,
                  ),
                ),
                if (_samples.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  QzButton(
                    label: l10n.wanQualityClear,
                    kind: QzButtonKind.ghost,
                    expand: true,
                    onPressed: _busy ? null : _clear,
                  ),
                ],
                const SizedBox(height: 8),
              ],
            ),
    );
  }
}
