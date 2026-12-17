// 风扇曲线模型与预设（纯逻辑，单测覆盖）。
//
// 固件 fancontrol 以 (start_temp, start_speed) → (full_speed_temp, max_speed)
// 的线性曲线驱动 PWM；App 侧固守最低转速联锁（≥30）并保证区间合法。
enum FanPreset { quiet, balanced, performance, custom }

class FanCurve {
  const FanCurve({
    required this.startTemp,
    required this.fullSpeedTemp,
    required this.startSpeed,
    required this.maxSpeed,
  });

  final int startTemp;
  final int fullSpeedTemp;
  final int startSpeed;
  final int maxSpeed;

  static const int minSpeed = 30;

  static const FanCurve quiet = FanCurve(
    startTemp: 40,
    fullSpeedTemp: 75,
    startSpeed: 50,
    maxSpeed: 180,
  );
  static const FanCurve balanced = FanCurve(
    startTemp: 32,
    fullSpeedTemp: 62,
    startSpeed: 72,
    maxSpeed: 220,
  );
  static const FanCurve performance = FanCurve(
    startTemp: 25,
    fullSpeedTemp: 50,
    startSpeed: 120,
    maxSpeed: 255,
  );

  /// QuartzWrt 出厂默认曲线（25→55°C，64→255），用于「恢复默认」。
  static const FanCurve factoryDefault = FanCurve(
    startTemp: 25,
    fullSpeedTemp: 55,
    startSpeed: 64,
    maxSpeed: 255,
  );

  static const Map<FanPreset, FanCurve> presets = {
    FanPreset.quiet: quiet,
    FanPreset.balanced: balanced,
    FanPreset.performance: performance,
  };

  static FanPreset presetOf(FanCurve c) {
    for (final e in presets.entries) {
      if (e.value == c) return e.key;
    }
    return FanPreset.custom;
  }

  bool get valid =>
      fullSpeedTemp > startTemp &&
      startSpeed >= minSpeed &&
      maxSpeed >= minSpeed &&
      startSpeed <= maxSpeed;

  /// 温度 → PWM（0..255）。低于起始温度为 0；区间内线性爬升；全速温度封顶。
  double pwmAt(double tempC) {
    if (tempC <= startTemp) return 0;
    if (tempC >= fullSpeedTemp) return maxSpeed.toDouble();
    final span = fullSpeedTemp - startTemp;
    if (span <= 0) return maxSpeed.toDouble();
    final ratio = (tempC - startTemp) / span;
    return startSpeed + (maxSpeed - startSpeed) * ratio;
  }

  int pwmIntAt(double tempC) => pwmAt(tempC).round().clamp(0, 255);

  int pwmPercentAt(double tempC) => pwmIntAt(tempC) * 100 ~/ 255;

  /// 用于预览/审核的简要描述，例如「32–62°C · 72→220」。
  String get summary => '$startTemp–$fullSpeedTemp°C · $startSpeed→$maxSpeed';

  FanCurve copyWith({
    int? startTemp,
    int? fullSpeedTemp,
    int? startSpeed,
    int? maxSpeed,
  }) => FanCurve(
    startTemp: startTemp ?? this.startTemp,
    fullSpeedTemp: fullSpeedTemp ?? this.fullSpeedTemp,
    startSpeed: startSpeed ?? this.startSpeed,
    maxSpeed: maxSpeed ?? this.maxSpeed,
  );

  @override
  bool operator ==(Object other) =>
      other is FanCurve &&
      other.startTemp == startTemp &&
      other.fullSpeedTemp == fullSpeedTemp &&
      other.startSpeed == startSpeed &&
      other.maxSpeed == maxSpeed;

  @override
  int get hashCode =>
      Object.hash(startTemp, fullSpeedTemp, startSpeed, maxSpeed);
}
