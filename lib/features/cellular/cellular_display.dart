// 蜂窝展示口径（与 Dashboard QModem 卡同源）：运营商 PLMN 名称、信号单位、
// 流量重置计划。数据缺省一律显示 "—"，不把 0/空串当有效值。
import '../../api/cellular.dart';
import '../../l10n/app_localizations.dart';

String cellularOperatorText(AppL10n l10n, CellularModem m) {
  final raw = m.operator.isNotEmpty ? m.operator : (m.sim?.isp ?? '');
  if (raw.isEmpty) return '';
  final name = switch (raw) {
    '46000' ||
    '46002' ||
    '46004' ||
    '46007' ||
    '46008' => l10n.cellularOperatorChinaMobile,
    '46001' || '46006' || '46009' => l10n.cellularOperatorChinaUnicom,
    '46003' || '46005' || '46011' => l10n.cellularOperatorChinaTelecom,
    _ => null,
  };
  return name == null ? raw : '$raw · $name';
}

String cellularResetText(AppL10n l10n, CellularTraffic? t) {
  if (t == null || !t.available) return '—';
  if (!t.resetEnabled) return l10n.cellularNoResetPlan;
  final time = '${t.resetHour.toString().padLeft(2, '0')}:00';
  return switch (t.resetType) {
    'monthly' => l10n.cellularResetMonthly(
      t.resetDay <= 0 ? 1 : t.resetDay,
      time,
    ),
    'weekly' => l10n.cellularResetWeekly(time),
    'daily' => l10n.cellularResetDaily(time),
    final type when type.isNotEmpty => '$type · $time',
    _ => l10n.cellularNoResetPlan,
  };
}

String cellularSignalText(CellularSignal? sig, {bool compact = false}) {
  if (sig == null) return '—';
  String withUnit(double? v, String unit) =>
      v == null ? '—' : '${v.toStringAsFixed(0)} $unit';
  final main = [
    'RSRQ ${withUnit(sig.rsrq, 'dB')}',
    'SINR ${withUnit(sig.sinr, 'dB')}',
  ].join(' · ');
  // 蜂窝卡半宽，RSSI 单独一行，避免行尾只剩一个分隔点。
  return compact ? main : '$main\nRSSI ${withUnit(sig.rssi, 'dBm')}';
}

/// 槽位能力表是否 0 基：Fibocom `simSlots=["0","1"]`；Quectel 为 `["1","2"]`。
bool simSlotsZeroBased(Iterable<String> slots) =>
    slots.any((s) => s.trim() == '0');

/// 快照 `sim.slot` 不带能力表：Fibocom 的 GTDUALSIM 是 0 基，其余按原值。
///
/// 快照里只有 `vendor` 可供判别；未知厂商按 1 基显示（宁可不动也不虚增）。
bool snapshotSimSlotZeroBased(String vendor) =>
    vendor.toLowerCase().contains('fibocom');

/// SIM 槽位：0 基 → 显示 1 基；1 基原样；非数字原样。
String displaySimSlot(String slot, {bool zeroBased = true}) {
  final s = slot.trim();
  final n = int.tryParse(s);
  if (n == null) return s;
  return '${zeroBased ? n + 1 : n}';
}

/// 双工：只接受 TDD/FDD；上游有时把 RAT（NR/LTE）塞进 duplex，显示「—」。
String displayDuplex(String duplex) {
  final v = duplex.trim().toUpperCase();
  return v == 'TDD' || v == 'FDD' ? v : '—';
}

String cellularCqiText(CellularModem m) {
  if (m.cqiUl == null && m.cqiDl == null) return '—';
  return '${m.cqiUl ?? '—'} / ${m.cqiDl ?? '—'}';
}

String cellularAmbrText(CellularModem m) {
  if (m.ambrUl == null && m.ambrDl == null) return '—';
  return '${m.ambrUl ?? '—'} / ${m.ambrDl ?? '—'} Mbps';
}

/// USB 链路速率（`null`/0 → "—"；版本存在时带 USB 版本）。
String cellularUsbSpeedText(CellularModem m) {
  final mbps = m.usbSpeedMbps;
  if (mbps == null || mbps <= 0) return '—';
  final ver = m.usbVersion.isEmpty ? '' : 'USB ${m.usbVersion} · ';
  return '$ver$mbps Mbps';
}

/// `get_mode` 的两种形态归一：字符串，或 `{"qmi":"1",...}` 对象。
String cellularUsbModeFromRaw(dynamic raw) {
  if (raw is String) return raw.trim();
  if (raw is Map) {
    for (final k in const ['qmi', 'mbim', 'ecm', 'rndis', 'ncm', 'gobinet']) {
      final v = raw[k];
      if (v == '1' || v == 1 || v == true) return k;
    }
  }
  return '';
}

/// `disabled_features` 两种形态：裸数组，或 `{disabled_features:[...]}`。
List<String> cellularDisabledFeatures(dynamic data) {
  final raw = data is Map ? data['disabled_features'] : data;
  if (raw is! List) return const [];
  return [
    for (final f in raw)
      if (f is String && f.trim().isNotEmpty) f.trim(),
  ];
}
