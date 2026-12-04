// Phase 2 设备只读状态（app-api device.*）。
//
// 只读：屏幕 / 风扇 / CPU 频率；能力由 device.caps 决定，无硬件整组隐藏。
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/token_manager.dart';
import '../state/app_state.dart';

class DeviceCap {
  const DeviceCap({this.supported = false});
  final bool supported;

  factory DeviceCap.fromJson(dynamic j) =>
      DeviceCap(supported: j is Map<String, dynamic> && j['supported'] == true);
}

class DeviceCaps {
  const DeviceCaps({
    this.screen = const DeviceCap(),
    this.fan = const DeviceCap(),
    this.cpufreq = const DeviceCap(),
  });

  final DeviceCap screen;
  final DeviceCap fan;
  final DeviceCap cpufreq;

  bool get anySupported =>
      screen.supported || fan.supported || cpufreq.supported;

  factory DeviceCaps.fromJson(Map<String, dynamic> j) => DeviceCaps(
    screen: DeviceCap.fromJson(j['screen']),
    fan: DeviceCap.fromJson(j['fan']),
    cpufreq: DeviceCap.fromJson(j['cpufreq']),
  );
}

class DeviceScreen {
  const DeviceScreen({
    this.supported = false,
    this.enabled = false,
    this.brightness = 0,
    this.theme = '',
    this.rotate = 0,
    this.interval = 0,
    this.pages = const [],
    this.statusFile = '',
    this.nightEnabled = false,
    this.nightStart = '',
    this.nightEnd = '',
  });

  final bool supported;
  final bool enabled;
  final int brightness;
  final String theme;
  final int rotate;
  final int interval;
  final List<String> pages;
  final String statusFile;
  final bool nightEnabled;
  final String nightStart;
  final String nightEnd;

  factory DeviceScreen.fromJson(Map<String, dynamic> j) {
    final night = j['night'];
    final n = night is Map<String, dynamic> ? night : const <String, dynamic>{};
    return DeviceScreen(
      supported: j['supported'] == true,
      enabled: j['enabled'] == true,
      brightness: (j['brightness'] as num?)?.toInt() ?? 0,
      theme: (j['theme'] as String?) ?? '',
      rotate: (j['rotate'] as num?)?.toInt() ?? 0,
      interval: (j['interval'] as num?)?.toInt() ?? 0,
      pages: (j['pages'] as List? ?? const []).whereType<String>().toList(
        growable: false,
      ),
      statusFile: (j['status_file'] as String?) ?? '',
      nightEnabled: n['enabled'] == true,
      nightStart: (n['start'] as String?) ?? '',
      nightEnd: (n['end'] as String?) ?? '',
    );
  }
}

class DeviceFan {
  const DeviceFan({
    this.supported = false,
    this.enabled = false,
    this.tempC = 0,
    this.pwm = 0,
    this.pwmMax = 0,
    this.startTemp = 0,
    this.fullSpeedTemp = 0,
    this.hysteresis = 0,
    this.startSpeed = 0,
    this.maxSpeed = 0,
    this.interval = 0,
  });

  final bool supported;
  final bool enabled;
  final double tempC;
  final int pwm;
  final int pwmMax;
  final int startTemp;
  final int fullSpeedTemp;
  final int hysteresis;
  final int startSpeed;
  final int maxSpeed;
  final int interval;

  factory DeviceFan.fromJson(Map<String, dynamic> j) => DeviceFan(
    supported: j['supported'] == true,
    enabled: j['enabled'] == true,
    tempC: (j['temp_c'] as num?)?.toDouble() ?? 0,
    pwm: (j['pwm'] as num?)?.toInt() ?? 0,
    pwmMax: (j['pwm_max'] as num?)?.toInt() ?? 0,
    startTemp: (j['start_temp'] as num?)?.toInt() ?? 0,
    fullSpeedTemp: (j['full_speed_temp'] as num?)?.toInt() ?? 0,
    hysteresis: (j['hysteresis'] as num?)?.toInt() ?? 0,
    startSpeed: (j['start_speed'] as num?)?.toInt() ?? 0,
    maxSpeed: (j['max_speed'] as num?)?.toInt() ?? 0,
    interval: (j['interval'] as num?)?.toInt() ?? 0,
  );
}

class DeviceCpufreq {
  const DeviceCpufreq({
    this.supported = false,
    this.governor = '',
    this.minKHz = 0,
    this.maxKHz = 0,
    this.curKHz = 0,
    this.available = const [],
  });

  final bool supported;
  final String governor;
  final int minKHz;
  final int maxKHz;
  final int curKHz;
  final List<String> available;

  factory DeviceCpufreq.fromJson(Map<String, dynamic> j) => DeviceCpufreq(
    supported: j['supported'] == true,
    governor: (j['governor'] as String?) ?? '',
    minKHz: (j['min_khz'] as num?)?.toInt() ?? 0,
    maxKHz: (j['max_khz'] as num?)?.toInt() ?? 0,
    curKHz: (j['cur_khz'] as num?)?.toInt() ?? 0,
    available: (j['available_governors'] as List? ?? const [])
        .whereType<String>()
        .toList(growable: false),
  );
}

class DeviceStatus {
  const DeviceStatus({this.caps, this.screen, this.fan, this.cpufreq});
  final DeviceCaps? caps;
  final DeviceScreen? screen;
  final DeviceFan? fan;
  final DeviceCpufreq? cpufreq;
}

class DeviceClient {
  const DeviceClient(this._tm);
  final TokenManager _tm;

  Future<DeviceCaps?> caps() async {
    final r = await _tm.call('device.caps');
    if (!r.ok) return null;
    return DeviceCaps.fromJson(r.data);
  }

  Future<DeviceScreen?> screen() async {
    final r = await _tm.call('device.screen.get');
    if (!r.ok) return null;
    return DeviceScreen.fromJson(r.data);
  }

  Future<DeviceFan?> fan() async {
    final r = await _tm.call('device.fan.get');
    if (!r.ok) return null;
    return DeviceFan.fromJson(r.data);
  }

  Future<DeviceCpufreq?> cpufreq() async {
    final r = await _tm.call('device.cpufreq.get');
    if (!r.ok) return null;
    return DeviceCpufreq.fromJson(r.data);
  }

  /// 屏幕写（亮度/主题/旋转；只传要改的字段）。成功返回 null。
  Future<String?> setScreen({
    int? brightness,
    String? theme,
    int? rotate,
    List<String>? pages,
  }) async {
    final args = <String, dynamic>{};
    if (brightness != null) args['brightness'] = brightness;
    if (theme != null) args['theme'] = theme;
    if (rotate != null) args['rotate'] = rotate;
    if (pages != null) args['pages'] = pages;
    if (args.isEmpty) return null;
    final r = await _tm.call('device.screen.set', args);
    return r.ok ? null : (r.error?.message ?? 'failed');
  }

  Future<String?> setScreenBrightness(int brightness) =>
      setScreen(brightness: brightness);

  Future<String?> setFan({
    bool? enabled,
    int? startTemp,
    int? fullSpeedTemp,
    int? startSpeed,
    int? maxSpeed,
    int? hysteresis,
    int? interval,
  }) async {
    final args = <String, dynamic>{};
    if (enabled != null) args['enabled'] = enabled;
    if (startTemp != null) args['start_temp'] = startTemp;
    if (fullSpeedTemp != null) args['full_speed_temp'] = fullSpeedTemp;
    if (startSpeed != null) args['start_speed'] = startSpeed;
    if (maxSpeed != null) args['max_speed'] = maxSpeed;
    if (hysteresis != null) args['hysteresis'] = hysteresis;
    if (interval != null) args['interval'] = interval;
    if (args.isEmpty) return null;
    final r = await _tm.call('device.fan.set', args);
    return r.ok ? null : (r.error?.message ?? 'failed');
  }

  Future<String?> setCpufreq({
    String? governor,
    int? minKHz,
    int? maxKHz,
  }) async {
    final args = <String, dynamic>{};
    if (governor != null) args['governor'] = governor;
    if (minKHz != null) args['min_khz'] = minKHz;
    if (maxKHz != null) args['max_khz'] = maxKHz;
    if (args.isEmpty) return null;
    final r = await _tm.call('device.cpufreq.set', args);
    return r.ok ? null : (r.error?.message ?? 'failed');
  }

  Future<DeviceStatus?> status() async {
    final c = await caps();
    if (c == null || !c.anySupported) return null;
    final results = await Future.wait<Object?>([
      if (c.screen.supported) screen() else Future.value(null),
      if (c.fan.supported) fan() else Future.value(null),
      if (c.cpufreq.supported) cpufreq() else Future.value(null),
    ]);
    var i = 0;
    final s = c.screen.supported ? results[i++] as DeviceScreen? : null;
    final f = c.fan.supported ? results[i++] as DeviceFan? : null;
    final p = c.cpufreq.supported ? results[i++] as DeviceCpufreq? : null;
    return DeviceStatus(caps: c, screen: s, fan: f, cpufreq: p);
  }
}

final deviceClientProvider = Provider<DeviceClient?>((ref) {
  final tm = ref.watch(tokenManagerProvider);
  return tm == null ? null : DeviceClient(tm);
});

final deviceStatusProvider = FutureProvider<DeviceStatus?>((ref) async {
  final client = ref.watch(deviceClientProvider);
  if (client == null) return null;
  return client.status();
});

final deviceCapsProvider = FutureProvider<DeviceCaps?>((ref) async {
  final client = ref.watch(deviceClientProvider);
  if (client == null) return null;
  return client.caps();
});
