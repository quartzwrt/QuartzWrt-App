import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/features/cellular/cellular_usage.dart';

void main() {
  test('plan json roundtrip and invalid fallback', () {
    const p = CellularUsagePlan(limitGb: 100, alertPct: 80, cycleStartDay: 1);
    final q = CellularUsagePlan.fromJson(p.toJson());
    expect(q.limitGb, 100);
    expect(q.hasLimit, isTrue);
    expect(CellularUsagePlan.fromJson({'limit_gb': 0}).hasLimit, isFalse);
    expect(CellularUsagePlan.fromJson({'alert_pct': 10}).alertPct, 50);
    expect(
      CellularUsagePlan.fromJson({'cycle_start_day': 31}).cycleStartDay,
      28,
    );
  });

  test('summary computes pct/remaining/alert/over', () {
    const plan = CellularUsagePlan(limitGb: 100, alertPct: 80);
    const gb = CellularUsageSummary.bytesPerGb;
    final s = CellularUsageSummary.compute(usedBytes: 80 * gb, plan: plan);
    expect(s.pct, closeTo(80, .001));
    expect(s.remainingBytes, 20 * gb);
    expect(s.alert, isTrue);
    expect(s.over, isFalse);

    final over = CellularUsageSummary.compute(usedBytes: 110 * gb, plan: plan);
    expect(over.over, isTrue);
    expect(over.remainingBytes, 0);
    expect(over.alert, isTrue);

    final low = CellularUsageSummary.compute(usedBytes: 10 * gb, plan: plan);
    expect(low.alert, isFalse);
    expect(low.over, isFalse);

    final noPlan = CellularUsageSummary.compute(
      usedBytes: 10 * gb,
      plan: const CellularUsagePlan(),
    );
    expect(noPlan.limitBytes, 0);
  });
}
