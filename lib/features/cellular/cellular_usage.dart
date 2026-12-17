// 蜂窝用量套餐（设计草稿 §13.1：三本账 / 本地估算 / 阈值提醒）。
//
// 仅保存用户设置的套餐上限（per router + modem），不伪造运营商账单；
// 用量数值始终来自快照 `traffic.rx_bytes + tx_bytes`（模组/路由器统计）。
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class CellularUsagePlan {
  const CellularUsagePlan({
    this.limitGb,
    this.alertPct = 80,
    this.cycleStartDay = 1,
  });

  /// 套餐上限（GB）；null = 未设置，不显示百分比/剩余。
  final int? limitGb;
  final int alertPct;
  final int cycleStartDay;

  bool get hasLimit => limitGb != null && limitGb! > 0;

  Map<String, dynamic> toJson() => {
    'limit_gb': limitGb,
    'alert_pct': alertPct,
    'cycle_start_day': cycleStartDay,
  };

  factory CellularUsagePlan.fromJson(Map<String, dynamic> j) {
    final raw = j['limit_gb'];
    final limit = raw is num ? raw.toInt() : int.tryParse('$raw');
    final alert = (j['alert_pct'] as num?)?.toInt() ?? 80;
    final day = (j['cycle_start_day'] as num?)?.toInt() ?? 1;
    return CellularUsagePlan(
      limitGb: limit != null && limit > 0 ? limit : null,
      alertPct: alert.clamp(50, 100),
      cycleStartDay: day.clamp(1, 28),
    );
  }
}

class CellularUsageSummary {
  const CellularUsageSummary({
    required this.usedBytes,
    required this.limitBytes,
    required this.pct,
    required this.remainingBytes,
    required this.alert,
    required this.over,
  });

  final int usedBytes;
  final int limitBytes;
  final double pct;
  final int remainingBytes;
  final bool alert;
  final bool over;

  static const bytesPerGb = 1024 * 1024 * 1024;

  factory CellularUsageSummary.compute({
    required int usedBytes,
    required CellularUsagePlan plan,
  }) {
    final limit = (plan.limitGb ?? 0) * bytesPerGb;
    final safeUsed = usedBytes < 0 ? 0 : usedBytes;
    if (limit <= 0) {
      return CellularUsageSummary(
        usedBytes: safeUsed,
        limitBytes: 0,
        pct: 0,
        remainingBytes: 0,
        alert: false,
        over: false,
      );
    }
    final pct = safeUsed / limit * 100;
    return CellularUsageSummary(
      usedBytes: safeUsed,
      limitBytes: limit,
      pct: pct,
      remainingBytes: safeUsed >= limit ? 0 : limit - safeUsed,
      alert: pct >= plan.alertPct,
      over: safeUsed >= limit,
    );
  }
}

class CellularUsageStore {
  const CellularUsageStore(this._prefs);

  final SharedPreferences _prefs;

  String _key(String routerId, String modemId) =>
      'qz.cellular.plan.$routerId.$modemId';

  CellularUsagePlan read(String routerId, String modemId) {
    final raw = _prefs.getString(_key(routerId, modemId));
    if (raw == null || raw.isEmpty) return const CellularUsagePlan();
    try {
      final j = jsonDecode(raw);
      if (j is Map<String, dynamic>) return CellularUsagePlan.fromJson(j);
    } catch (_) {
      // 损坏数据降级为未设置
    }
    return const CellularUsagePlan();
  }

  Future<void> write(
    String routerId,
    String modemId,
    CellularUsagePlan plan,
  ) async {
    if (!plan.hasLimit) {
      await _prefs.remove(_key(routerId, modemId));
      return;
    }
    await _prefs.setString(_key(routerId, modemId), jsonEncode(plan.toJson()));
  }
}
