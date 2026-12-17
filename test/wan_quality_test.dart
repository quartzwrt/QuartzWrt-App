import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/features/router/wan_quality.dart';

void main() {
  test('qualityLevel thresholds', () {
    expect(
      qualityLevel(ok: true, latencyMs: 40, lossPct: 0),
      QualityLevel.good,
    );
    expect(
      qualityLevel(ok: true, latencyMs: 180, lossPct: 0),
      QualityLevel.fair,
    );
    expect(
      qualityLevel(ok: true, latencyMs: 50, lossPct: 8),
      QualityLevel.fair,
    );
    expect(
      qualityLevel(ok: true, latencyMs: 320, lossPct: 0),
      QualityLevel.poor,
    );
    expect(
      qualityLevel(ok: true, latencyMs: 50, lossPct: 30),
      QualityLevel.poor,
    );
    expect(
      qualityLevel(ok: false, latencyMs: 0, lossPct: 100),
      QualityLevel.offline,
    );
  });

  test('hourly buckets align to 24 hours and aggregate', () {
    final now = DateTime(2026, 12, 17, 15, 30);
    final t1 = DateTime(2026, 12, 17, 14, 5).millisecondsSinceEpoch;
    final t2 = DateTime(2026, 12, 17, 14, 45).millisecondsSinceEpoch;
    final t3 = DateTime(2026, 12, 17, 9, 0).millisecondsSinceEpoch;
    final buckets = qualityHourlyBuckets([
      QualitySample(ts: t1, latencyMs: 40, lossPct: 0, ok: true),
      QualitySample(ts: t2, latencyMs: 60, lossPct: 10, ok: true),
      QualitySample(ts: t3, latencyMs: 500, lossPct: 0, ok: true),
    ], now: now);
    expect(buckets.length, 24);
    expect(buckets.last.hourStart, DateTime(2026, 12, 17, 15));
    final h14 = buckets[23 - 1]; // 14:00
    expect(h14.count, 2);
    expect(h14.latencyMs, closeTo(50, .01));
    expect(h14.lossPct, closeTo(5, .01));
    expect(h14.level, QualityLevel.fair);
    final h9 = buckets.firstWhere((b) => b.hourStart.hour == 9);
    expect(h9.count, 1);
    expect(h9.level, QualityLevel.poor);
    expect(buckets.last.hasData, isFalse);
    expect(buckets.last.level, QualityLevel.noData);
  });

  test('events derivation', () {
    final events = deriveQualityEvents([
      QualitySample(ts: 100, ok: false, lossPct: 100),
      QualitySample(ts: 200, ok: true, latencyMs: 40, lossPct: 0),
      QualitySample(ts: 300, ok: true, latencyMs: 200, lossPct: 0),
      QualitySample(ts: 400, ok: true, latencyMs: 50, lossPct: 12),
    ]);
    expect(events.length, 3);
    expect(events.first.kind, QualityEventKind.packetLoss);
    expect(events[1].kind, QualityEventKind.highLatency);
    expect(events.last.kind, QualityEventKind.offline);
  });
}
