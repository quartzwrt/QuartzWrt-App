import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/features/settings/fan_curve.dart';

void main() {
  test('presets satisfy interlock and ordering', () {
    for (final c in FanCurve.presets.values) {
      expect(c.valid, isTrue, reason: c.summary);
      expect(c.startSpeed, greaterThanOrEqualTo(FanCurve.minSpeed));
      expect(c.maxSpeed, greaterThanOrEqualTo(FanCurve.minSpeed));
      expect(c.fullSpeedTemp, greaterThan(c.startTemp));
    }
  });

  test('pwm curve is zero below start, linear inside, capped at max', () {
    const c = FanCurve(
      startTemp: 30,
      fullSpeedTemp: 70,
      startSpeed: 64,
      maxSpeed: 224,
    );
    expect(c.pwmAt(20), 0);
    expect(c.pwmAt(30), 0);
    expect(c.pwmAt(50), closeTo(144, 0.001));
    expect(c.pwmAt(70), 224);
    expect(c.pwmAt(90), 224);
    expect(c.pwmPercentAt(50), 56);
    expect(c.summary, '30–70°C · 64→224');
  });

  test('factoryDefault matches QuartzWrt defaults and is valid', () {
    expect(FanCurve.factoryDefault.valid, isTrue);
    expect(FanCurve.factoryDefault.summary, '25–55°C · 64→255');
    expect(FanCurve.presetOf(FanCurve.factoryDefault), FanPreset.custom);
  });

  test('presetOf matches known presets else custom', () {
    expect(FanCurve.presetOf(FanCurve.quiet), FanPreset.quiet);
    expect(FanCurve.presetOf(FanCurve.balanced), FanPreset.balanced);
    expect(FanCurve.presetOf(FanCurve.performance), FanPreset.performance);
    expect(
      FanCurve.presetOf(FanCurve.balanced.copyWith(startTemp: 31)),
      FanPreset.custom,
    );
  });

  test('valid rejects low speeds and inverted ranges', () {
    expect(FanCurve.quiet.copyWith(startSpeed: 20).valid, isFalse);
    expect(FanCurve.quiet.copyWith(startSpeed: 200).valid, isFalse);
    expect(FanCurve.quiet.copyWith(fullSpeedTemp: 40).valid, isFalse);
  });
}
