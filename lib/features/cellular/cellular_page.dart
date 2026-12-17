// 蜂窝 tab（IA v3）：概览 / 连接 / SIM 与短信 / 系统四个内部页签。
//
// 数据面 = 快照 `cellular`（契约 §3.9，与 Dashboard 卡同源）；动作面 = app-api
// `qmodem.*` 转发条目（拨号/断开/重拨）。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/cellular.dart';
import '../../core/theme.dart';
import '../../format.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import '../../widgets/sparkline.dart';
import '../actions/actions.dart';
import 'cellular_display.dart';
import 'cellular_usage.dart';

/// 蜂窝内部页签（IA v3）：概览 / 连接 / SIM 与短信 / 系统。
enum _CellularTab { overview, connection, simSms, system }

class CellularPage extends ConsumerStatefulWidget {
  const CellularPage({super.key});

  @override
  ConsumerState<CellularPage> createState() => _CellularPageState();
}

class _CellularPageState extends ConsumerState<CellularPage> {
  /// 多模组切换（顶部 segmented；仅 1 个模组时不显示）。
  int _modemIndex = 0;
  _CellularTab _tab = _CellularTab.overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final snap = ref.watch(snapshotProvider).data;
    final cellular = snap?.cellular;

    if (cellular == null || !cellular.shown) {
      return Scaffold(
        appBar: QzAppBar(titleText: l10n.navCellular),
        body: QzRefresh(
          onRefresh: () => ref.read(snapshotProvider.notifier).refreshNow(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: t.well,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: t.border),
                  ),
                  child: Center(
                    child: QzIcon(
                      QzIcons.navCellular,
                      size: 30,
                      color: t.faint,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.cellularUnavailableTitle,
                textAlign: TextAlign.center,
                style: QuartzType.heroTitle.copyWith(color: t.text),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.cellularUnavailableBody,
                textAlign: TextAlign.center,
                style: QuartzType.sub.copyWith(color: t.muted, height: 1.55),
              ),
              const SizedBox(height: 20),
              QzListGroup(
                children: [
                  QzListRow(
                    first: true,
                    compact: true,
                    icon: QzIcons.package,
                    title: l10n.cellularUnavailableStep1,
                    showChevron: false,
                  ),
                  QzListRow(
                    compact: true,
                    icon: QzIcons.sim,
                    title: l10n.cellularUnavailableStep2,
                    showChevron: false,
                  ),
                  QzListRow(
                    compact: true,
                    icon: QzIcons.globe,
                    title: l10n.cellularUnavailableStep3,
                    showChevron: false,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              QzButton(
                label: l10n.retry,
                onPressed: () {
                  ref.read(snapshotProvider.notifier).refreshNow();
                },
                expand: true,
              ),
              const SizedBox(height: 10),
              Text(
                l10n.cellularUnavailableHint,
                textAlign: TextAlign.center,
                style: QuartzType.caption.copyWith(color: t.faint),
              ),
            ],
          ),
        ),
      );
    }

    final idx = _modemIndex.clamp(0, cellular.modems.length - 1);
    final modem = cellular.modems[idx];

    return Scaffold(
      appBar: QzAppBar(
        titleText: l10n.navCellular,
        trailingText: modem.traffic?.available == true
            ? l10n.cellularCumulativeUsage(
                fmtBytes(modem.traffic!.rxBytes + modem.traffic!.txBytes),
              )
            : null,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: QzTabs<_CellularTab>(
              values: _CellularTab.values,
              selected: _tab,
              labelOf: (v) => switch (v) {
                _CellularTab.overview => l10n.cellularTabOverview,
                _CellularTab.connection => l10n.cellularTabConnection,
                _CellularTab.simSms => l10n.cellularTabSimSms,
                _CellularTab.system => l10n.cellularTabSystem,
              },
              onChanged: (v) => setState(() => _tab = v),
              margin: const EdgeInsets.only(bottom: 4),
            ),
          ),
          Expanded(
            child: QzRefresh(
              onRefresh: () => ref.read(snapshotProvider.notifier).refreshNow(),
              child: ListView(
                key: ValueKey(_tab),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 8),
                  if (cellular.modems.length > 1) ...[
                    _modemSwitcher(cellular, idx),
                    const SizedBox(height: 12),
                  ],
                  _dashboardCard(
                    context,
                    modem,
                    tab: _tab,
                    wanIp: snap?.wanCellular == true
                        ? (snap?.wan['ipv4'] as String? ?? '')
                        : '',
                  ),
                  if (_tab == _CellularTab.overview) ...[
                    _usageCard(context, modem),
                    _dialActions(context, modem),
                  ],
                  if (_tab == _CellularTab.simSms) _simSafety(context),
                  _entryGroups(context, _tab),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 多模组顶部切换器（决策 D8′）。
  Widget _modemSwitcher(Cellular cellular, int idx) {
    return QzSegmented<int>(
      values: [for (var i = 0; i < cellular.modems.length; i++) i],
      selected: idx,
      labelOf: (i) {
        final m = cellular.modems[i];
        return m.model.isNotEmpty ? '${m.id} · ${m.model}' : m.id;
      },
      onChanged: (i) => setState(() => _modemIndex = i),
      margin: const EdgeInsets.only(bottom: 12),
    );
  }

  CellularUsageStore? _usageStore() {
    try {
      return CellularUsageStore(ref.read(prefsProvider));
    } catch (_) {
      return null;
    }
  }

  CellularUsagePlan _loadPlan(String modemId) {
    final routerId = ref.read(activeRouterProvider)?.id ?? '';
    return _usageStore()?.read(routerId, modemId) ?? const CellularUsagePlan();
  }

  Future<void> _editPlan(CellularModem m) async {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final routerId = ref.read(activeRouterProvider)?.id ?? '';
    final store = _usageStore();
    if (store == null) return;
    final cur = store.read(routerId, m.id);
    const opts = <int?>[50, 100, 200, null];
    await showQzSheet<void>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.cellularUsagePlanSheetTitle,
            textAlign: TextAlign.center,
            style: QuartzType.heroTitle.copyWith(color: t.text),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.cellularUsagePlanDesc,
            textAlign: TextAlign.center,
            style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
          ),
          const SizedBox(height: 8),
          for (final (i, gb) in opts.indexed)
            QzListRow(
              first: i == 0,
              title: gb == null
                  ? l10n.cellularUsagePlanNone
                  : l10n.cellularUsagePlanGB(gb),
              showChevron: false,
              trailing: cur.limitGb == gb
                  ? QzIcon(QzIcons.check, size: 18, color: t.accent)
                  : null,
              onTap: () async {
                await store.write(
                  routerId,
                  m.id,
                  CellularUsagePlan(
                    limitGb: gb,
                    alertPct: cur.alertPct,
                    cycleStartDay: cur.cycleStartDay,
                  ),
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (mounted) setState(() {});
              },
            ),
          const SizedBox(height: 8),
          QzButton(
            label: l10n.close,
            kind: QzButtonKind.plain,
            expand: true,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  Widget _usageCard(BuildContext context, CellularModem m) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final traffic = m.traffic;
    final available = traffic?.available == true;
    final plan = _loadPlan(m.id);
    final used = available ? traffic!.rxBytes + traffic.txBytes : 0;
    final sum = available
        ? CellularUsageSummary.compute(usedBytes: used, plan: plan)
        : null;
    return QuartzCard(
      title: l10n.cellularUsageTitle,
      trailing: QzHeaderAction(
        label: l10n.cellularUsageSetPlan,
        onTap: () => _editPlan(m),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!available || sum == null)
            Text(
              l10n.cellularUsageUnavailable,
              style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
            )
          else if (plan.hasLimit) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${fmtBytes(sum.usedBytes)} / ${plan.limitGb} GB',
                    style: QuartzType.bodyStrong.copyWith(
                      color: t.text,
                      fontSize: 16,
                    ),
                  ),
                ),
                QzChip(
                  '${sum.pct.toStringAsFixed(0)}%',
                  kind: sum.over
                      ? QzChipKind.danger
                      : (sum.alert ? QzChipKind.warn : QzChipKind.native),
                ),
              ],
            ),
            const SizedBox(height: 8),
            QzBar(
              pct: (sum.pct / 100).clamp(0.0, 1.0),
              color: sum.over ? t.err : (sum.alert ? t.warn : t.accent),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.cellularUsageRemaining(fmtBytes(sum.remainingBytes)),
              style: QuartzType.caption.copyWith(color: t.muted),
            ),
            if (sum.alert) ...[
              const SizedBox(height: 4),
              Text(
                sum.over
                    ? l10n.cellularUsageOver
                    : l10n.cellularUsageAlert(plan.alertPct),
                style: QuartzType.caption.copyWith(
                  color: sum.over ? t.err : t.warn,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ] else ...[
            Text(
              '${fmtBytes(used)} · ${l10n.cellularUsageNoPlan}',
              style: QuartzType.bodyStrong.copyWith(
                color: t.text,
                fontSize: 16,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            l10n.cellularUsageNote,
            style: QuartzType.caption.copyWith(color: t.faint, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _simSafety(BuildContext context) {
    final l10n = AppL10n.of(context);
    return InfoBanner(
      title: l10n.cellularPinPukTitle,
      body: '${l10n.cellularPinPukBody}\n${l10n.cellularSmsPrivacy}',
      kind: DotKind.warn,
    );
  }

  /// Dashboard QModem 卡：状态头 + KPI 2×2 + Radio/Cell & SIM/Connection/Hardware。
  Widget _dashboardCard(
    BuildContext context,
    CellularModem m, {
    required _CellularTab tab,
    String wanIp = '',
  }) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final sig = m.signal;
    final cell = m.primaryCell;
    final ci = m.cellInfo;
    final dial = m.dial;
    final traffic = m.traffic;
    final sim = m.sim;
    final settings = m.settings;
    final q = rsrpQuality(sig?.rsrp);
    final bars = q.bars;
    final tone = switch (q.key) {
      'ok' => t.ok,
      'warn' => t.warn,
      'err' => t.err,
      _ => t.muted,
    };
    final gradeText = switch (q.grade) {
      1 => l10n.rsrpExcellent,
      2 => l10n.rsrpGood,
      3 => l10n.rsrpFair,
      4 => l10n.rsrpWeak,
      5 => l10n.rsrpPoor,
      _ => l10n.rsrpNoSignal,
    };
    final bandRaw = (cell?.band.isNotEmpty ?? false)
        ? cell!.band
        : (ci?.band ?? '');
    final band = bandRaw.replaceFirst(RegExp(r'^(LTE|NR)\s+'), '');
    final mono = TextStyle(
      fontFamily: 'monospace',
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: t.text,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final monoSmall = TextStyle(
      fontFamily: 'monospace',
      fontSize: 11.5,
      color: t.text,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // cell_info（结构字段）优先，get_current_band（实时小区）兜底。
    String pick(String primary, String fallback) =>
        primary.isNotEmpty ? primary : fallback;
    String dash(String v) => v.isEmpty ? '—' : v;
    String simStatusValue(String v) =>
        v.toLowerCase() == 'ready' ? l10n.simStatusReady : v;
    String yesNo(bool v) => v ? l10n.yesLabel : l10n.noLabel;
    String connectStatusValue() {
      final raw = m.connectStatus.trim();
      final lower = raw.toLowerCase();
      if (lower == 'yes' || lower == 'connected') {
        return l10n.cellularDialConnected;
      }
      if (lower == 'no') return l10n.cellularDialDisconnected;
      if (raw.isNotEmpty) return raw;
      return dial?.running == true ? l10n.cellularDialConnected : '';
    }

    final ulBw = pick(ci?.ulBandwidth ?? '', cell?.ulBandwidth ?? '');
    final dlBw = pick(ci?.dlBandwidth ?? '', cell?.dlBandwidth ?? '');
    final bwText = ulBw.isEmpty && dlBw.isEmpty
        ? '—'
        : '${dash(ulBw)} / ${dash(dlBw)} MHz';
    final mccMnc = (ci?.mcc.isNotEmpty ?? false)
        ? '${ci!.mcc} / ${dash(ci.mnc)}'
        : '—';
    final scs = pick(cell?.scs ?? '', ci?.scs ?? '');
    final ipv4 = dial?.ipv4.isNotEmpty == true ? dial!.ipv4 : wanIp;

    Widget kpi(String label, Widget value, {Widget? sub}) => Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
        decoration: BoxDecoration(
          color: t.well.withValues(alpha: t.panelAlpha),
          borderRadius: BorderRadius.circular(QuartzRadii.sm),
          border: Border.all(color: t.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: t.faint,
                letterSpacing: .4,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            value,
            if (sub != null) ...[
              const SizedBox(height: 3),
              DefaultTextStyle(
                style: TextStyle(
                  fontSize: 9.5,
                  fontFamily: 'monospace',
                  color: t.faint,
                ),
                child: sub,
              ),
            ],
          ],
        ),
      ),
    );

    // KPI 同行两张卡等高（信号卡含两行副文本 + 曲线）。
    Widget pair(Widget left, Widget right) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [left, const SizedBox(width: 8), right],
      ),
    );

    Widget kv(String label, String value, {Widget? valueWidget}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(label, style: QuartzType.caption.copyWith(color: t.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child:
                  valueWidget ??
                  Text(
                    value.isEmpty ? '—' : value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: monoSmall,
                  ),
            ),
          ),
        ],
      ),
    );

    Widget section(String title, List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: .6,
            color: t.faint,
          ),
        ),
        ...rows,
      ],
    );

    final statusRow = Row(
      children: [
        StatusDot(m.registered ? DotKind.ok : DotKind.err),
        Text(
          m.registered ? l10n.cellularRegistered : l10n.cellularNotRegistered,
          style: QuartzType.body.copyWith(color: t.text),
        ),
        if (m.networkMode.isNotEmpty) ...[
          const SizedBox(width: 7),
          QzChip(m.networkMode, kind: QzChipKind.muted),
        ],
        if (cellularOperatorText(l10n, m).isNotEmpty) ...[
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              cellularOperatorText(l10n, m),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: QuartzType.caption.copyWith(color: t.muted),
            ),
          ),
        ],
      ],
    );

    final radioSection = section(l10n.cellularRadioSection, [
      kv(l10n.cellularBandLabel, dash(bandRaw)),
      kv(l10n.cellularArfcnLabel, pick(cell?.channel ?? '', ci?.arfcn ?? '')),
      kv(l10n.cellularPciLabel, pick(cell?.pci ?? '', ci?.pci ?? '')),
      kv(l10n.cellularBwLabel, bwText),
      kv(l10n.cellularScsLabel, scs.isEmpty ? '' : '$scs kHz'),
      kv(l10n.cellularDuplexLabel, displayDuplex(ci?.duplex ?? '')),
    ]);
    final cellSection = section(l10n.cellularCellSection, [
      kv(l10n.cellularMccMncLabel, mccMnc),
      kv(l10n.cellularTacLabel, ci?.tac ?? ''),
      kv(l10n.cellularCellIdLabel, ci?.cellId ?? ''),
    ]);
    final connectionSection = section(l10n.cellularConnectionSection, [
      kv(
        'IPv4',
        ipv4,
        valueWidget: QzIpValue(
          value: ipv4,
          showLabel: l10n.ipClickToReveal,
          hideLabel: l10n.ipClickToHide,
          style: monoSmall,
        ),
      ),
      kv(l10n.cellularCqiLabel, cellularCqiText(m)),
      kv(l10n.cellularAmbrLabel, cellularAmbrText(m)),
      kv(l10n.cellularUsbMode, settings?.usbMode ?? ''),
      kv(l10n.cellularUsbSpeed, cellularUsbSpeedText(m)),
      kv(l10n.cellularPreferenceLabel, settings?.prefer ?? ''),
    ]);
    final simSection = section(l10n.cellularSimLabel, [
      kv(l10n.cellularSimStatusLabel, simStatusValue(sim?.status ?? '')),
      kv(
        l10n.cellularSimSlotLabel,
        displaySimSlot(
          sim?.slot ?? '',
          zeroBased: snapshotSimSlotZeroBased(m.vendor),
        ),
      ),
      kv(l10n.cellularSwitchableLabel, yesNo(sim?.switchable == true)),
    ]);
    final hardwareSection = section(l10n.cellularHardwareSection, [
      kv(l10n.cellularManufacturerLabel, _capitalize(m.vendor)),
      kv(l10n.cellularRevisionLabel, m.firmware),
      kv(l10n.cellularAtPort, m.atPort),
      kv(
        l10n.cellularVoltageLabel,
        m.voltageMv == null ? '—' : '${m.voltageMv} mV',
      ),
      kv(
        l10n.cellularTemp,
        m.tempC == null ? '—' : '${m.tempC!.toStringAsFixed(1)} °C',
      ),
      kv(l10n.cellularConnectStatusLabel, connectStatusValue()),
    ]);

    final body = <Widget>[statusRow];
    switch (tab) {
      case _CellularTab.overview:
        body
          ..add(const SizedBox(height: 8))
          ..add(
            pair(
              kpi(
                l10n.cellularSignal,
                Row(
                  children: [
                    Text(
                      sig?.rsrp == null ? '—' : sig!.rsrp!.toStringAsFixed(0),
                      style: mono.copyWith(fontSize: 19, color: tone),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'dBm',
                      style: TextStyle(fontSize: 9.5, color: t.faint),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      gradeText,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: tone,
                      ),
                    ),
                    const Spacer(),
                    _bars(bars, tone),
                  ],
                ),
                sub: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cellularSignalText(sig)),
                    if (sig?.series != null &&
                        sig!.series!.rsrp.length > 1) ...[
                      const SizedBox(height: 3),
                      Sparkline(
                        data: sig.series!.rsrp,
                        color: tone,
                        height: 26,
                      ),
                    ],
                  ],
                ),
              ),
              kpi(
                l10n.cellularRate,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _rateCell(
                        l10n.bandixDownload,
                        dial?.running == true
                            ? formatBitRate(dial!.rxBps)
                            : '—',
                        mono.copyWith(fontSize: 14, color: t.accent),
                        t,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _rateCell(
                        l10n.bandixUpload,
                        dial?.running == true
                            ? formatBitRate(dial!.txBps)
                            : '—',
                        mono.copyWith(fontSize: 14),
                        t,
                      ),
                    ),
                  ],
                ),
                sub: Text(
                  dial?.running == true
                      ? l10n.cellularDialConnected
                      : l10n.cellularDialDisconnected,
                ),
              ),
            ),
          )
          ..add(const SizedBox(height: 8))
          ..add(
            pair(
              kpi(
                l10n.cellularCumulative,
                Text(
                  traffic?.available == true ? fmtBytes(traffic!.rxBytes) : '—',
                  style: mono.copyWith(fontSize: 17),
                ),
                sub: Text(
                  traffic?.available == true
                      ? '${fmtBytes(traffic!.txBytes)} ↑ · ${cellularResetText(l10n, traffic)}\n${l10n.cellularTrafficNote}'
                      : l10n.unknownValue,
                ),
              ),
              kpi(
                l10n.cellularServingCell,
                Text(
                  band.isEmpty ? '—' : band,
                  style: mono.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                sub: Text(
                  'PCI ${dash(pick(cell?.pci ?? '', ci?.pci ?? ''))} · '
                  'ARFCN ${dash(pick(cell?.channel ?? '', ci?.arfcn ?? ''))}',
                ),
              ),
            ),
          );
        final bandChips = <String>[];
        for (final c in m.servingCells) {
          if (c.band.isNotEmpty) {
            bandChips.add(
              [c.band, if (c.dlBandwidth.isNotEmpty) c.dlBandwidth].join(' · '),
            );
          }
        }
        if (bandChips.isEmpty && bandRaw.isNotEmpty) {
          bandChips.add([bandRaw, if (dlBw.isNotEmpty) dlBw].join(' · '));
        }
        if (bandChips.isNotEmpty) {
          body
            ..add(const SizedBox(height: 10))
            ..add(
              Text(
                l10n.cellularConnectedBands,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .6,
                  color: t.faint,
                ),
              ),
            )
            ..add(const SizedBox(height: 6))
            ..add(
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final b in bandChips)
                    QzChip(
                      b,
                      kind: b.toUpperCase().contains('NR')
                          ? QzChipKind.generic
                          : QzChipKind.muted,
                    ),
                ],
              ),
            );
        }
      case _CellularTab.connection:
        body
          ..add(radioSection)
          ..add(cellSection)
          ..add(connectionSection);
      case _CellularTab.simSms:
        body.add(simSection);
      case _CellularTab.system:
        body.add(hardwareSection);
    }

    return QuartzCard(
      title: 'QuartzModem · ${m.title}',
      trailing: (tab == _CellularTab.overview || tab == _CellularTab.system)
          ? QzHeaderAction(
              label: '${l10n.cellularAdvanced} →',
              onTap: () => context.push('/cellular/advanced'),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: body,
      ),
    );
  }

  Widget _rateCell(
    String label,
    String value,
    TextStyle style,
    QuartzTokens t,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 9, color: t.faint)),
        const SizedBox(height: 1),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, maxLines: 1, style: style),
        ),
      ],
    );
  }

  Widget _bars(int filled, Color on) {
    return Row(
      children: [
        for (var i = 0; i < 5; i++)
          Container(
            width: 9,
            height: 6,
            margin: const EdgeInsets.only(left: 2),
            decoration: BoxDecoration(
              color: i < filled ? on : on.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
      ],
    );
  }

  Widget _dialActions(BuildContext context, CellularModem m) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final running = m.dial?.running == true;
    return QuartzCard(
      title: l10n.cellularDial,
      child: Column(
        children: [
          Row(
            children: [
              StatusDot(running ? DotKind.ok : DotKind.off),
              Text(
                running
                    ? l10n.cellularDialConnected
                    : l10n.cellularDialDisconnected,
                style: QuartzType.bodyStrong.copyWith(color: t.text),
              ),
              const Spacer(),
              if (m.dial?.ipv4.isNotEmpty == true)
                QzIpValue(
                  value: m.dial!.ipv4,
                  showLabel: l10n.ipClickToReveal,
                  hideLabel: l10n.ipClickToHide,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11.5,
                    color: t.muted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: QzButton(
                  label: running ? l10n.cellularHang : l10n.cellularDialNow,
                  kind: running ? QzButtonKind.danger : QzButtonKind.primary,
                  expand: true,
                  onPressed: () => _runDial(
                    running ? 'qmodem.hang' : 'qmodem.dial',
                    running ? l10n.cellularHang : l10n.cellularDialNow,
                    m,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: QzButton(
                  label: l10n.cellularRedial,
                  kind: QzButtonKind.plain,
                  expand: true,
                  onPressed: () =>
                      _runDial('qmodem.redial', l10n.cellularRedial, m),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _runDial(String actionId, String label, CellularModem m) async {
    final l10n = AppL10n.of(context);
    final tm = ref.read(tokenManagerProvider);
    if (tm == null) return;
    if (actionId != 'qmodem.dial') {
      final ok = await showConfirmSheet(
        context,
        title: label,
        body: actionId == 'qmodem.hang'
            ? l10n.cellularHangWarning
            : l10n.cellularRedialWarning,
        confirmLabel: l10n.confirm,
        cancelLabel: l10n.cancel,
      );
      if (!ok) return;
    }
    final spec = ActionSpec(
      id: actionId,
      label: label,
      argsOf: () => {'config_section': m.id},
    );
    final r = await runAction(tm, spec);
    if (!mounted) return;
    showQzToast(
      context,
      r.ok ? l10n.actionDone : l10n.actionFailed(r.message),
      kind: r.ok ? QzToastKind.ok : QzToastKind.err,
    );
    ref.read(snapshotProvider.notifier).refreshNow();
  }

  /// 入口层级对齐 qmodem 网页端：拨号 / 高级模组设置 / 短信与 SIM。
  /// 模组信息与拨号概览就是本页顶部，不再重复入口。
  Widget _entryGroups(BuildContext context, _CellularTab tab) {
    final l10n = AppL10n.of(context);
    QzListRow row({
      required String title,
      required String subtitle,
      required String route,
      bool first = false,
    }) => QzListRow(
      first: first,
      compact: true,
      title: title,
      subtitle: subtitle,
      onTap: () => context.push(route),
    );

    final groups = <Widget>[];
    void group(String label, List<QzListRow> rows) {
      if (rows.isEmpty) return;
      groups
        ..add(QzSectionLabel(label))
        ..add(
          QzListGroup(
            margin: const EdgeInsets.only(bottom: 14),
            children: rows,
          ),
        );
    }

    switch (tab) {
      case _CellularTab.overview:
        group(l10n.cellularGroupDial, [
          row(
            title: l10n.cellularEntryLog,
            subtitle: l10n.cellularEntryLogSub,
            route: '/cellular/log',
            first: true,
          ),
        ]);
      case _CellularTab.connection:
        group(l10n.cellularGroupAdvanced, [
          row(
            title: l10n.cellularEntryNetwork,
            subtitle: l10n.cellularEntryNetworkSub,
            route: '/cellular/network',
            first: true,
          ),
          row(
            title: l10n.cellularEntryNeighbor,
            subtitle: l10n.cellularEntryNeighborSub,
            route: '/cellular/neighbor',
          ),
        ]);
      case _CellularTab.simSms:
        group(l10n.cellularGroupMessages, [
          row(
            title: l10n.cellularEntrySms,
            subtitle: l10n.cellularEntrySmsSub,
            route: '/cellular/sms',
            first: true,
          ),
          row(
            title: l10n.cellularEntrySim,
            subtitle: l10n.cellularEntrySimSub,
            route: '/cellular/sim',
          ),
        ]);
      case _CellularTab.system:
        group(l10n.cellularGroupAdvanced, [
          row(
            title: l10n.cellularEntryAt,
            subtitle: l10n.cellularEntryAtSub,
            route: '/cellular/at',
            first: true,
          ),
          row(
            title: l10n.cellularEntryMaintenance,
            subtitle: l10n.cellularEntryMaintenanceSub,
            route: '/cellular/advanced',
          ),
        ]);
    }

    if (groups.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: groups,
      ),
    );
  }
}

String _capitalize(String v) =>
    v.isEmpty ? '' : v[0].toUpperCase() + v.substring(1);
