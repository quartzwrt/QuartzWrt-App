// Phase 2 M1：device.* 模型与只读设备页。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/device.dart';
import 'package:quartzwrt_app/core/theme.dart';
import 'package:quartzwrt_app/features/settings/device_page.dart';
import 'package:quartzwrt_app/l10n/app_localizations.dart';

void main() {
  test('device models parse NL68K shapes', () {
    final c = DeviceCaps.fromJson({
      'screen': {'supported': true},
      'fan': {'supported': true},
      'cpufreq': {'supported': false},
    });
    expect(c.anySupported, isTrue);
    expect(c.cpufreq.supported, isFalse);

    final s = DeviceScreen.fromJson({
      'supported': true,
      'enabled': true,
      'brightness': 80,
      'theme': 'dark',
      'rotate': 180,
      'interval': 8,
      'pages': ['overview', 'network'],
      'night': {'enabled': true, 'start': '23:00', 'end': '07:00'},
    });
    expect(s.brightness, 80);
    expect(s.pages, ['overview', 'network']);
    expect(s.nightStart, '23:00');

    final f = DeviceFan.fromJson({
      'supported': true,
      'pwm': 135,
      'pwm_max': 255,
      'temp_c': 33.125,
    });
    expect(f.pwm, 135);
    expect(f.tempC, 33.125);

    final p = DeviceCpufreq.fromJson({
      'supported': true,
      'governor': 'schedutil',
      'available_governors': ['ondemand', 'schedutil'],
    });
    expect(p.governor, 'schedutil');
    expect(p.available.length, 2);
  });

  testWidgets('device page renders read-only cards', (tester) async {
    final status = DeviceStatus(
      caps: const DeviceCaps(
        screen: DeviceCap(supported: true),
        fan: DeviceCap(supported: true),
        cpufreq: DeviceCap(supported: true),
      ),
      screen: const DeviceScreen(
        supported: true,
        enabled: true,
        brightness: 80,
        theme: 'dark',
        rotate: 180,
        pages: ['overview', 'network'],
      ),
      fan: const DeviceFan(
        supported: true,
        enabled: true,
        pwm: 135,
        pwmMax: 255,
        tempC: 33.1,
        startTemp: 25,
        fullSpeedTemp: 40,
      ),
      cpufreq: const DeviceCpufreq(
        supported: true,
        governor: 'schedutil',
        curKHz: 1800000,
        minKHz: 816000,
        maxKHz: 1992000,
        available: ['ondemand', 'schedutil'],
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [deviceStatusProvider.overrideWith((ref) async => status)],
        child: MaterialApp(
          theme: buildQuartzTheme(Brightness.light),
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: const DevicePage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Screen display'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('Fan control'), findsOneWidget);
    expect(find.text('135 / 255 · 53%'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('CPU frequency'), findsOneWidget);
    expect(find.text('schedutil'), findsOneWidget);
    expect(find.text('1800 MHz'), findsOneWidget);
  });
  testWidgets('brightness edit sheet opens', (tester) async {
    final status = DeviceStatus(
      caps: const DeviceCaps(screen: DeviceCap(supported: true)),
      screen: const DeviceScreen(supported: true, brightness: 80),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [deviceStatusProvider.overrideWith((ref) async => status)],
        child: MaterialApp(
          theme: buildQuartzTheme(Brightness.light),
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: const DevicePage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Brightness'), findsWidgets);
    expect(find.text('80%'), findsWidgets);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('180°'), findsWidgets);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Brightness'), findsOneWidget);
  });

  testWidgets('fan edit sheet offers presets and curve preview', (
    tester,
  ) async {
    final status = DeviceStatus(
      caps: const DeviceCaps(fan: DeviceCap(supported: true)),
      fan: const DeviceFan(
        supported: true,
        enabled: true,
        pwm: 99,
        pwmMax: 255,
        tempC: 30.6,
        startTemp: 25,
        fullSpeedTemp: 55,
        startSpeed: 64,
        maxSpeed: 255,
        hysteresis: 3,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [deviceStatusProvider.overrideWith((ref) async => status)],
        child: MaterialApp(
          theme: buildQuartzTheme(Brightness.light),
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: const DevicePage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Custom'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Quiet'), findsOneWidget);
    expect(find.text('Balanced'), findsOneWidget);
    expect(find.text('Performance'), findsOneWidget);
    expect(find.text('Curve preview'), findsOneWidget);
    expect(find.textContaining('30.6°C'), findsWidgets);
    expect(find.textContaining('PWM 99/255'), findsOneWidget);
    expect(find.text('Restore defaults'), findsOneWidget);
    await tester.tap(find.text('Quiet'));
    await tester.pumpAndSettle();
    expect(find.text('40–75°C · 50→180'), findsOneWidget);
    expect(find.textContaining('Lower speeds'), findsOneWidget);
    await tester.ensureVisible(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });
}
