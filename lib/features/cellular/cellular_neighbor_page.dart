// 蜂窝 · 邻区与小区锁定（设计草稿 §13.1 / §14.3）：
// 预检 → 快照 → 确认 → 执行 → 读回 → 90 秒确认 / 蜂窝健康检查自动回滚。
// 多厂商方言（FM350 +EMMCHLCK 需重启模组；FM150/Quectel +GTCELLLOCK）由
// qmodem 上游翻译；App 负责安全流程与 FM350 重启提示。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/cellular.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import 'cellular_lock_guard.dart';
import 'lock_safety.dart';
import 'qmodem_client.dart';

class CellularNeighborPage extends ConsumerStatefulWidget {
  const CellularNeighborPage({super.key, required this.section});

  final String section;

  @override
  ConsumerState<CellularNeighborPage> createState() =>
      _CellularNeighborPageState();
}

class _CellularNeighborPageState extends ConsumerState<CellularNeighborPage> {
  bool _loaded = false;
  bool _busy = false;
  String _error = '';
  List<Map<String, dynamic>> _lte = const [];
  List<Map<String, dynamic>> _nr = const [];
  CellLockState _cellLock = const CellLockState();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final client = ref.read(qmodemClientProvider);
    if (client == null) return;
    setState(() => _busy = true);
    final r = await client.call('qmodem.neighborcell', section: widget.section);
    if (!mounted) return;
    final raw = r.map['neighborcell'] is Map<String, dynamic>
        ? r.map['neighborcell'] as Map<String, dynamic>
        : r.map;
    List<Map<String, dynamic>> list(String key) =>
        (raw[key] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList(growable: false);
    setState(() {
      _loaded = true;
      _busy = false;
      _error = r.ok ? '' : r.message;
      _lte = list('LTE');
      _nr = list('NR');
      _cellLock = parseCellLock(r);
    });
  }

  CellularModem? _modem() {
    final modems =
        ref.read(snapshotProvider).data?.cellular?.modems ??
        const <CellularModem>[];
    for (final m in modems) {
      if (m.id == widget.section) return m;
    }
    return null;
  }

  bool _needsReset() {
    final m = _modem();
    return modemLikelyNeedsResetForCellLock(m?.model ?? '', m?.vendor ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final empty = _lte.isEmpty && _nr.isEmpty;
    return Scaffold(
      appBar: QzAppBar(
        title: Text(
          l10n.cellularEntryNeighbor,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        actions: [
          QzIconButton(
            icon: QzIcons.refresh,
            tooltip: l10n.refresh,
            onTap: _busy ? null : _load,
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: QzSpinner(size: 22))
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Text(
                  l10n.cellularNeighborLockHint,
                  style: QuartzType.caption.copyWith(color: t.faint),
                ),
                const SizedBox(height: 8),
                if (_error.isNotEmpty)
                  InfoBanner(
                    title: l10n.actionFailed(_error),
                    body: l10n.cellularRetryHint,
                  ),
                _lockCard(l10n, t),
                if (empty)
                  QuartzCard(
                    title: l10n.cellularEntryNeighbor,
                    child: Text(
                      _error.isNotEmpty
                          ? l10n.actionFailed(_error)
                          : l10n.cellularNeighborEmpty,
                      style: QuartzType.caption.copyWith(color: t.faint),
                    ),
                  )
                else ...[
                  if (_lte.isNotEmpty)
                    _cellCard(l10n, l10n.cellularNeighborLte, '0', _lte),
                  if (_nr.isNotEmpty)
                    _cellCard(l10n, l10n.cellularNeighborNr, '1', _nr),
                ],
                const SizedBox(height: 8),
              ],
            ),
    );
  }

  Widget _lockCard(AppL10n l10n, QuartzTokens t) {
    final locked = _cellLock.locked;
    return QuartzCard(
      title: l10n.cellularCellLockTitle,
      trailing: QzChip(
        locked ? l10n.cellularCellLockCurrent : l10n.cellularCellLockNone,
        kind: locked ? QzChipKind.warn : QzChipKind.muted,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!locked)
            Text(
              l10n.lockUnlocked,
              style: TextStyle(fontSize: 13, color: t.text),
            )
          else ...[
            KvRow(
              l10n.cellularCellLockCurrent,
              _cellLockSummary(),
              first: true,
            ),
            if (_cellLock.rat.isNotEmpty)
              KvRow(l10n.cellularBandLabel, _cellLock.rat),
            if (_cellLock.arfcn.isNotEmpty)
              KvRow(l10n.cellularArfcnLabel, _cellLock.arfcn),
            if (_cellLock.pci.isNotEmpty)
              KvRow(l10n.cellularPciLabel, _cellLock.pci),
            if (_cellLock.scs.isNotEmpty)
              KvRow(l10n.cellularScsLabel, _cellLock.scs),
            if (_cellLock.band.isNotEmpty)
              KvRow(l10n.cellularConnectedBands, _cellLock.band),
          ],
          const SizedBox(height: 8),
          if (locked)
            QzButton(
              label: l10n.cellularCellLockUnlock,
              kind: QzButtonKind.danger,
              expand: true,
              onPressed: _busy ? null : _unlockCell,
            )
          else if (_needsReset())
            Text(
              l10n.cellularCellLockRebootHint,
              style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
            ),
        ],
      ),
    );
  }

  String _cellLockSummary() {
    final s = _cellLock;
    return [
      if (s.rat.isNotEmpty) s.rat,
      if (s.arfcn.isNotEmpty) 'ARFCN ${s.arfcn}',
      if (s.pci.isNotEmpty) 'PCI ${s.pci}',
      if (s.band.isNotEmpty) 'B${s.band}',
    ].join(' · ');
  }

  String _rowValue(Map<String, dynamic> e, String key) {
    final raw = e[key];
    if (raw == null) return '';
    final s = raw.toString().trim();
    return s == 'null' ? '' : s;
  }

  Future<void> _lockCell(String rat, Map<String, dynamic> row) async {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final client = ref.read(qmodemClientProvider);
    if (client == null || _busy) return;
    final arfcn = _rowValue(row, 'arfcn');
    final pci = _rowValue(row, 'pci');
    final band = _rowValue(row, 'band');
    if (arfcn.isEmpty || pci.isEmpty) {
      showQzToast(context, l10n.cellularCellLockNoArfcn, kind: QzToastKind.err);
      return;
    }
    final req = CellLockRequest(
      rat: rat,
      pci: pci,
      arfcn: arfcn,
      band: band,
      scs: rat == '1' ? '1' : '',
    );

    // 预检 + 快照原状态。
    setState(() => _busy = true);
    final pre = await client.call(
      'qmodem.neighborcell',
      section: widget.section,
    );
    if (!mounted) return;
    if (!pre.ok) {
      setState(() => _busy = false);
      showQzToast(
        context,
        l10n.actionFailed(pre.message),
        kind: QzToastKind.err,
      );
      return;
    }
    final prev = parseCellLock(pre);
    setState(() {
      _busy = false;
      _cellLock = prev;
    });

    final fm350 = _needsReset();
    final ok = await showQzSheet<bool>(
      context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.lockPreflightTitle,
              textAlign: TextAlign.center,
              style: QuartzType.heroTitle.copyWith(color: t.text),
            ),
            const SizedBox(height: 8),
            QzListRow(
              first: true,
              title: l10n.lockPreflightCurrent,
              subtitle: prev.locked
                  ? _cellLockSummaryFrom(prev)
                  : l10n.lockUnlocked,
              showChevron: false,
            ),
            QzListRow(
              title: l10n.lockPreflightTarget,
              subtitle:
                  '${req.ratLabel} · ARFCN ${req.arfcn} · PCI ${req.pci}'
                  '${req.band.isNotEmpty ? ' · B${req.band}' : ''}',
              showChevron: false,
            ),
            const SizedBox(height: 10),
            InfoBanner(
              title: l10n.cellularCellLockTitle,
              body: [
                l10n.lockPreflightWarning,
                if (fm350) l10n.cellularCellLockNeedsReboot,
              ].join('\n'),
              kind: DotKind.warn,
            ),
            Row(
              children: [
                Expanded(
                  child: QzButton(
                    label: l10n.cancel,
                    kind: QzButtonKind.plain,
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: QzButton(
                    label: l10n.confirm,
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;

    await _applyCell(
      client: client,
      req: req,
      prev: prev,
      fm350: fm350,
      isUnlock: false,
    );
  }

  String _cellLockSummaryFrom(CellLockState s) => [
    if (s.rat.isNotEmpty) s.rat,
    if (s.arfcn.isNotEmpty) 'ARFCN ${s.arfcn}',
    if (s.pci.isNotEmpty) 'PCI ${s.pci}',
    if (s.band.isNotEmpty) 'B${s.band}',
  ].join(' · ');

  Future<void> _unlockCell() async {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final client = ref.read(qmodemClientProvider);
    if (client == null || _busy) return;
    setState(() => _busy = true);
    final pre = await client.call(
      'qmodem.neighborcell',
      section: widget.section,
    );
    if (!mounted) return;
    if (!pre.ok) {
      setState(() => _busy = false);
      showQzToast(
        context,
        l10n.actionFailed(pre.message),
        kind: QzToastKind.err,
      );
      return;
    }
    final prev = parseCellLock(pre);
    setState(() {
      _busy = false;
      _cellLock = prev;
    });
    if (!prev.locked) {
      showQzToast(context, l10n.lockUnlocked, kind: QzToastKind.warn);
      return;
    }
    final fm350 = _needsReset();
    final ok = await showQzSheet<bool>(
      context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.lockPreflightTitle,
              textAlign: TextAlign.center,
              style: QuartzType.heroTitle.copyWith(color: t.text),
            ),
            const SizedBox(height: 8),
            QzListRow(
              first: true,
              title: l10n.lockPreflightCurrent,
              subtitle: _cellLockSummaryFrom(prev),
              showChevron: false,
            ),
            QzListRow(
              title: l10n.lockPreflightTarget,
              subtitle: l10n.lockUnlocked,
              showChevron: false,
            ),
            const SizedBox(height: 10),
            InfoBanner(
              title: l10n.cellularCellLockTitle,
              body: [
                l10n.lockPreflightWarning,
                if (fm350) l10n.cellularCellLockNeedsReboot,
              ].join('\n'),
              kind: DotKind.warn,
            ),
            Row(
              children: [
                Expanded(
                  child: QzButton(
                    label: l10n.cancel,
                    kind: QzButtonKind.plain,
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: QzButton(
                    label: l10n.confirm,
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await _applyCell(
      client: client,
      req: const CellLockRequest(rat: '0', pci: '', arfcn: ''),
      prev: prev,
      fm350: fm350,
      isUnlock: true,
    );
  }

  Future<void> _applyCell({
    required QmodemClient client,
    required CellLockRequest req,
    required CellLockState prev,
    required bool fm350,
    required bool isUnlock,
  }) async {
    final l10n = AppL10n.of(context);
    setState(() => _busy = true);
    final r = await client.call(
      'qmodem.set_neighborcell',
      section: widget.section,
      args: {'params': isUnlock ? cellUnlockParamsJson() : req.toJson()},
    );
    if (!mounted) return;
    final err = cellLockApplyError(r, isUnlock: isUnlock);
    if (err != null) {
      setState(() => _busy = false);
      showQzToast(context, l10n.actionFailed(err), kind: QzToastKind.err);
      return;
    }

    // 读回校验（4 × 800ms）。
    var matched = false;
    var latest = prev;
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      final rr = await client.call(
        'qmodem.neighborcell',
        section: widget.section,
      );
      if (rr.ok) {
        latest = parseCellLock(rr);
        matched = isUnlock ? !latest.locked : cellLockMatches(latest, req);
        if (matched) break;
      }
    }
    if (!mounted) return;
    if (!matched) {
      if (fm350) {
        // FM350: 写入记录立即保存但需重启模组才生效。
        setState(() {
          _busy = false;
          _cellLock = latest;
        });
        await _fm350PendingReboot();
        await _load();
        return;
      }
      await client.call(
        'qmodem.set_neighborcell',
        section: widget.section,
        args: {'params': cellLockRollbackJson(prev)},
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _cellLock = latest;
      });
      showQzToast(
        context,
        l10n.cellularCellLockReadbackFailed,
        kind: QzToastKind.err,
      );
      await _load();
      return;
    }
    setState(() {
      _busy = false;
      _cellLock = latest;
    });
    await ref.read(snapshotProvider.notifier).refreshNow();
    if (!mounted) return;

    final outcome = await showCellularLockGuard(
      context,
      rollback: () async {
        await client.call(
          'qmodem.set_neighborcell',
          section: widget.section,
          args: {'params': cellLockRollbackJson(prev)},
        );
        await ref.read(snapshotProvider.notifier).refreshNow();
      },
      refreshHealth: () => ref.read(snapshotProvider.notifier).refreshNow(),
      healthy: () =>
          cellularHealthy(ref.read(snapshotProvider).data, widget.section),
      timeoutSeconds: 90,
    );
    if (!mounted) return;
    switch (outcome) {
      case CellularLockOutcome.confirmed:
        showQzToast(context, l10n.lockGuardKept, kind: QzToastKind.ok);
      case CellularLockOutcome.rolledBack:
        showQzToast(context, l10n.lockGuardRolledBack, kind: QzToastKind.warn);
      case CellularLockOutcome.autoRolledBack:
        showQzToast(
          context,
          l10n.lockGuardRollbackTimeout,
          kind: QzToastKind.warn,
        );
      case CellularLockOutcome.healthRolledBack:
        showQzToast(
          context,
          l10n.lockGuardRollbackHealth,
          kind: QzToastKind.err,
        );
    }
    await _load();
    ref.read(snapshotProvider.notifier).refreshNow();
  }

  Future<void> _fm350PendingReboot() async {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    await showQzSheet<void>(
      context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.cellularCellLockTitle,
              textAlign: TextAlign.center,
              style: QuartzType.heroTitle.copyWith(color: t.text),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.cellularCellLockNeedsReboot,
              textAlign: TextAlign.center,
              style: QuartzType.sub.copyWith(color: t.muted, height: 1.5),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: QzButton(
                    label: l10n.cellularCellLockRebootLater,
                    kind: QzButtonKind.plain,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: QzButton(
                    label: l10n.cellularCellLockRebootNow,
                    kind: QzButtonKind.danger,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _rebootModem();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rebootModem() async {
    final l10n = AppL10n.of(context);
    final client = ref.read(qmodemClientProvider);
    if (client == null) return;
    final ok = await showConfirmSheet(
      context,
      title: l10n.cellularCellLockRebootNow,
      body: l10n.lockPreflightWarning,
      confirmLabel: l10n.confirm,
      cancelLabel: l10n.cancel,
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    await client.call(
      'qmodem.reboot',
      section: widget.section,
      args: {'params': '{"method":"soft"}'},
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showQzToast(
      context,
      l10n.cellularCellLockNeedsReboot,
      kind: QzToastKind.ok,
    );
    ref.read(snapshotProvider.notifier).refreshNow();
  }

  Widget _cellCard(
    AppL10n l10n,
    String title,
    String rat,
    List<Map<String, dynamic>> rows,
  ) {
    final t = QuartzTokens.of(context);
    String v(Map<String, dynamic> e, String key) {
      final s = _rowValue(e, key);
      return s.isEmpty ? '—' : s;
    }

    return QuartzCard(
      title: '$title · ${rows.length}',
      child: Column(
        children: [
          for (final (i, e) in rows.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: i == 0
                  ? null
                  : BoxDecoration(
                      border: Border(top: BorderSide(color: t.border)),
                    ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'PCI ${v(e, 'pci')}',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: t.text,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'ARFCN ${v(e, 'arfcn')} · B${v(e, 'band')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11.5,
                            color: t.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'RSRP ${v(e, 'ss_rsrp') == '—' ? v(e, 'rsrp') : v(e, 'ss_rsrp')} dBm · '
                          'RSRQ ${v(e, 'ss_rsrq') == '—' ? v(e, 'rsrq') : v(e, 'ss_rsrq')} dB',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10.5,
                            color: t.muted,
                          ),
                        ),
                      ),
                      QzButton(
                        label: l10n.cellularCellLockAction,
                        kind: QzButtonKind.ghost,
                        size: QzButtonSize.small,
                        onPressed:
                            _busy ||
                                _rowValue(e, 'arfcn').isEmpty ||
                                _rowValue(e, 'pci').isEmpty
                            ? null
                            : () => _lockCell(rat, e),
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
