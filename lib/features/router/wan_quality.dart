// WAN/5G 质量监测纯逻辑（设计草稿 §13.3）：24h 分桶、分级、异常事件、本地存储。
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum QualityLevel { good, fair, poor, offline, noData }

class QualitySample {
  const QualitySample({
    required this.ts,
    this.gatewayMs = 0,
    this.latencyMs = 0,
    this.jitterMs = 0,
    this.lossPct = 0,
    this.ok = true,
  });

  final int ts;
  final double gatewayMs;
  final double latencyMs;
  final double jitterMs;
  final double lossPct;
  final bool ok;

  Map<String, dynamic> toJson() => {
    'ts': ts,
    'gateway_ms': gatewayMs,
    'latency_ms': latencyMs,
    'jitter_ms': jitterMs,
    'loss_pct': lossPct,
    'ok': ok,
  };

  factory QualitySample.fromJson(Map<String, dynamic> j) => QualitySample(
    ts: (j['ts'] as num?)?.toInt() ?? 0,
    gatewayMs: (j['gateway_ms'] as num?)?.toDouble() ?? 0,
    latencyMs: (j['latency_ms'] as num?)?.toDouble() ?? 0,
    jitterMs: (j['jitter_ms'] as num?)?.toDouble() ?? 0,
    lossPct: (j['loss_pct'] as num?)?.toDouble() ?? 0,
    ok: j['ok'] != false,
  );
}

QualityLevel qualityLevel({
  required bool ok,
  required double latencyMs,
  required double lossPct,
}) {
  if (!ok) return QualityLevel.offline;
  if (lossPct > 20 || latencyMs > 300) return QualityLevel.poor;
  if (lossPct >= 5 || latencyMs > 150) return QualityLevel.fair;
  return QualityLevel.good;
}

class QualityHourBucket {
  const QualityHourBucket({
    required this.hourStart,
    this.count = 0,
    this.latencyMs = 0,
    this.lossPct = 0,
    this.okCount = 0,
  });

  final DateTime hourStart;
  final int count;
  final double latencyMs;
  final double lossPct;
  final int okCount;

  bool get hasData => count > 0;

  QualityLevel get level {
    if (!hasData) return QualityLevel.noData;
    if (okCount == 0) return QualityLevel.offline;
    return qualityLevel(ok: true, latencyMs: latencyMs, lossPct: lossPct);
  }
}

/// 最近 24 小时按小时分桶（本地时间整点对齐；now 供测试注入）。
List<QualityHourBucket> qualityHourlyBuckets(
  List<QualitySample> samples, {
  DateTime? now,
}) {
  final n = now ?? DateTime.now();
  final end = DateTime(n.year, n.month, n.day, n.hour);
  final start = end.subtract(const Duration(hours: 23));
  final groups = <int, List<QualitySample>>{};
  for (final s in samples) {
    if (s.ts <= 0) continue;
    final d = DateTime.fromMillisecondsSinceEpoch(s.ts);
    final h = DateTime(d.year, d.month, d.day, d.hour);
    final ms = h.millisecondsSinceEpoch;
    if (h.isBefore(start) || h.isAfter(end)) continue;
    groups.putIfAbsent(ms, () => []).add(s);
  }
  return [
    for (var i = 0; i < 24; i++)
      () {
        final h = start.add(Duration(hours: i));
        final list =
            groups[h.millisecondsSinceEpoch] ?? const <QualitySample>[];
        if (list.isEmpty) {
          return QualityHourBucket(hourStart: h);
        }
        final okList = list.where((s) => s.ok).toList();
        final lat = okList.isEmpty
            ? 0.0
            : okList.map((s) => s.latencyMs).reduce((a, b) => a + b) /
                  okList.length;
        final loss =
            list.map((s) => s.lossPct).reduce((a, b) => a + b) / list.length;
        return QualityHourBucket(
          hourStart: h,
          count: list.length,
          latencyMs: lat,
          lossPct: loss,
          okCount: okList.length,
        );
      }(),
  ];
}

enum QualityEventKind { offline, highLatency, packetLoss }

class QualityEvent {
  const QualityEvent({required this.ts, required this.kind, this.value = 0});
  final int ts;
  final QualityEventKind kind;
  final double value;
}

/// 从采样序列提取异常事件（最近在前，最多 [limit] 条）。
List<QualityEvent> deriveQualityEvents(
  List<QualitySample> samples, {
  int limit = 20,
}) {
  final out = <QualityEvent>[];
  final sorted = [...samples]..sort((a, b) => b.ts.compareTo(a.ts));
  for (final s in sorted) {
    if (!s.ok) {
      out.add(QualityEvent(ts: s.ts, kind: QualityEventKind.offline));
    } else if (s.lossPct > 5) {
      out.add(
        QualityEvent(
          ts: s.ts,
          kind: QualityEventKind.packetLoss,
          value: s.lossPct,
        ),
      );
    } else if (s.latencyMs > 150) {
      out.add(
        QualityEvent(
          ts: s.ts,
          kind: QualityEventKind.highLatency,
          value: s.latencyMs,
        ),
      );
    }
    if (out.length >= limit) break;
  }
  return out;
}

class WanQualityStore {
  const WanQualityStore(this._prefs);
  final SharedPreferences _prefs;

  String _key(String routerId) => 'qz.wan.quality.$routerId';

  List<QualitySample> read(String routerId) {
    final raw = _prefs.getString(_key(routerId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      final out = <QualitySample>[];
      for (final e in list) {
        if (e is Map<String, dynamic>) out.add(QualitySample.fromJson(e));
      }
      out.sort((a, b) => a.ts.compareTo(b.ts));
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<List<QualitySample>> append(
    String routerId,
    QualitySample sample, {
    int keep = 300,
  }) async {
    final list = [...read(routerId), sample];
    final trimmed = list.length > keep
        ? list.sublist(list.length - keep)
        : list;
    await _prefs.setString(
      _key(routerId),
      jsonEncode(trimmed.map((e) => e.toJson()).toList()),
    );
    return trimmed;
  }

  Future<void> clear(String routerId) => _prefs.remove(_key(routerId));
}
