// Phase 2 M1：设备只读状态（屏幕 / 风扇 / CPU 频率）。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/device.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/quartz.dart';
import 'fan_curve.dart';

class DevicePage extends ConsumerWidget {
  const DevicePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final st = ref.watch(deviceStatusProvider);
    return Scaffold(
      appBar: QzAppBar(
        title: Text(
          l10n.deviceTitle,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: st.when(
        loading: () => const Center(child: QzSpinner(size: 22)),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: InfoBanner(
            title: l10n.configLoadFailedTitle,
            body: l10n.errConnect,
          ),
        ),
        data: (s) {
          if (s == null || s.caps?.anySupported != true) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.deviceNone,
                style: QuartzType.body.copyWith(color: t.muted),
              ),
            );
          }
          final cards = <Widget>[
            if (s.screen?.supported == true)
              _screen(context, ref, l10n, s.screen!),
            if (s.fan?.supported == true) _fan(context, ref, l10n, s.fan!),
            if (s.cpufreq?.supported == true)
              _cpufreq(context, ref, l10n, s.cpufreq!),
          ];
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              const SizedBox(height: 8),
              ...cards,
              if (cards.isEmpty)
                Text(
                  l10n.deviceNone,
                  style: QuartzType.body.copyWith(color: t.muted),
                ),
              const SizedBox(height: 8),
            ],
          );
        },
      ),
    );
  }

  Widget _screen(
    BuildContext context,
    WidgetRef ref,
    AppL10n l10n,
    DeviceScreen s,
  ) {
    final yes = s.enabled ? l10n.yesLabel : l10n.noLabel;
    final night = s.nightEnabled
        ? [s.nightStart, s.nightEnd].where((x) => x.isNotEmpty).join(' – ')
        : l10n.deviceOff;
    return QuartzCard(
      title: l10n.screenDisplay,
      trailing: QzHeaderAction(
        label: l10n.deviceEdit,
        onTap: () => _editScreen(context, ref, s),
      ),
      child: Column(
        children: [
          KvRow(l10n.deviceEnabled, yes, first: true),
          KvRow(l10n.deviceBrightness, '${s.brightness}%'),
          KvRow(l10n.deviceTheme, s.theme.isEmpty ? '—' : s.theme),
          KvRow(l10n.deviceRotate, '${s.rotate}°'),
          KvRow(l10n.deviceInterval, l10n.deviceSeconds(s.interval)),
          KvRow(l10n.devicePages, s.pages.isEmpty ? '—' : s.pages.join(' · ')),
          KvRow(l10n.deviceNight, night),
        ],
      ),
    );
  }

  String _fanPresetName(AppL10n l10n, FanPreset p) => switch (p) {
    FanPreset.quiet => l10n.fanPresetQuiet,
    FanPreset.balanced => l10n.fanPresetBalanced,
    FanPreset.performance => l10n.fanPresetPerformance,
    FanPreset.custom => l10n.fanPresetCustom,
  };

  String _fanPresetDesc(AppL10n l10n, FanPreset p) => switch (p) {
    FanPreset.quiet => l10n.fanPresetQuietDesc,
    FanPreset.balanced => l10n.fanPresetBalancedDesc,
    FanPreset.performance => l10n.fanPresetPerformanceDesc,
    FanPreset.custom => l10n.fanPresetCustomDesc,
  };

  Widget _fan(BuildContext context, WidgetRef ref, AppL10n l10n, DeviceFan f) {
    final t = QuartzTokens.of(context);
    final temp = f.tempC > 0 ? '${f.tempC.toStringAsFixed(1)} °C' : '—';
    final pwmMax = f.pwmMax > 0 ? f.pwmMax : 255;
    final pwmPct = (f.pwm * 100 / pwmMax).round();
    final pwm = f.pwmMax > 0 ? '${f.pwm} / ${f.pwmMax} · $pwmPct%' : '${f.pwm}';
    final curve = (f.startTemp > 0 || f.fullSpeedTemp > 0)
        ? '${f.startTemp} °C → ${f.fullSpeedTemp} °C'
        : '—';
    final speed = (f.startSpeed > 0 || f.maxSpeed > 0)
        ? '${f.startSpeed} / ${f.maxSpeed}'
        : '—';
    final preset = FanCurve.presetOf(
      FanCurve(
        startTemp: f.startTemp,
        fullSpeedTemp: f.fullSpeedTemp,
        startSpeed: f.startSpeed,
        maxSpeed: f.maxSpeed,
      ),
    );
    return QuartzCard(
      title: l10n.fanControl,
      trailing: QzHeaderAction(
        label: l10n.deviceEdit,
        onTap: () => _editFan(context, ref, f),
      ),
      child: Column(
        children: [
          KvRow(l10n.fanPresetLabel, _fanPresetName(l10n, preset), first: true),
          KvRow(l10n.deviceEnabled, f.enabled ? l10n.yesLabel : l10n.noLabel),
          KvRow(l10n.tempLabel, temp),
          KvRow(l10n.devicePwm, pwm),
          KvRow(l10n.deviceCurve, curve),
          KvRow(l10n.deviceSpeed, speed),
          KvRow(l10n.deviceHysteresis, '${f.hysteresis} °C'),
          KvRow(l10n.deviceInterval, l10n.deviceSeconds(f.interval)),
          const SizedBox(height: 4),
          Text(
            l10n.deviceFanMinInterlock,
            style: QuartzType.caption.copyWith(color: t.muted, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _cpufreq(
    BuildContext context,
    WidgetRef ref,
    AppL10n l10n,
    DeviceCpufreq c,
  ) {
    String mhz(int khz) =>
        khz > 0 ? '${(khz / 1000).toStringAsFixed(0)} MHz' : '—';
    return QuartzCard(
      title: l10n.cpuFrequency,
      trailing: QzHeaderAction(
        label: l10n.deviceEdit,
        onTap: () => _editCpufreq(context, ref, c),
      ),
      child: Column(
        children: [
          KvRow(
            l10n.deviceGovernor,
            c.governor.isEmpty ? '—' : c.governor,
            first: true,
          ),
          KvRow(l10n.deviceCurrentFreq, mhz(c.curKHz)),
          KvRow(l10n.deviceMinFreq, mhz(c.minKHz)),
          KvRow(l10n.deviceMaxFreq, mhz(c.maxKHz)),
          KvRow(
            l10n.deviceAvailableGovernors,
            c.available.isEmpty ? '—' : c.available.join(' · '),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmReview(
    BuildContext context,
    List<(String, String, String)> changes,
  ) async {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final ok = await showQzSheet<bool>(
      context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.deviceReviewTitle,
              textAlign: TextAlign.center,
              style: QuartzType.heroTitle.copyWith(color: t.text),
            ),
            const SizedBox(height: 8),
            for (final (i, c) in changes.indexed)
              QzListRow(
                first: i == 0,
                title: c.$1,
                subtitle: '${c.$2} → ${c.$3}',
                showChevron: false,
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: QzButton(
                    label: l10n.cancel,
                    kind: QzButtonKind.plain,
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: QzButton(
                    label: l10n.confirm,
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return ok == true;
  }

  Future<void> _editScreen(
    BuildContext context,
    WidgetRef ref,
    DeviceScreen s,
  ) async {
    final l10n = AppL10n.of(context);
    var brightness = s.brightness.clamp(10, 100).toDouble();
    var theme = const ['auto', 'light', 'dark'].contains(s.theme)
        ? s.theme
        : 'auto';
    var rotate = const [0, 90, 180, 270].contains(s.rotate) ? s.rotate : 0;
    final pages = s.pages.toSet();
    final pageOrder = const ['overview', 'network', 'cellular', 'system'];
    final picked =
        await showQzSheet<
          ({int brightness, String theme, int rotate, List<String> pages})
        >(
          context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setSheet) {
              final t = QuartzTokens.of(ctx);
              return SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.screenDisplay,
                        textAlign: TextAlign.center,
                        style: QuartzType.heroTitle.copyWith(color: t.text),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${brightness.round()}%',
                        textAlign: TextAlign.center,
                        style: QuartzType.metric.copyWith(color: t.accent),
                      ),
                      const SizedBox(height: 4),
                      QzSlider(
                        value: brightness,
                        min: 10,
                        max: 100,
                        onChanged: (v) => setSheet(() => brightness = v),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.deviceTheme,
                        style: QuartzType.label.copyWith(color: t.muted),
                      ),
                      const SizedBox(height: 4),
                      QzSegmented<String>(
                        values: const ['auto', 'light', 'dark'],
                        selected: theme,
                        labelOf: (v) => switch (v) {
                          'light' => l10n.modeLight,
                          'dark' => l10n.modeDark,
                          _ => l10n.followSystem,
                        },
                        onChanged: (v) => setSheet(() => theme = v),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.deviceRotate,
                        style: QuartzType.label.copyWith(color: t.muted),
                      ),
                      const SizedBox(height: 4),
                      QzSegmented<int>(
                        values: const [0, 90, 180, 270],
                        selected: rotate,
                        labelOf: (v) => '$v°',
                        onChanged: (v) => setSheet(() => rotate = v),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.devicePages,
                        style: QuartzType.label.copyWith(color: t.muted),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final p in pageOrder)
                            QzChoiceChip(
                              label: switch (p) {
                                'overview' => l10n.navOverview,
                                'network' => l10n.routerGroupNetwork,
                                'cellular' => l10n.navCellular,
                                _ => l10n.cellularTabSystem,
                              },
                              selected: pages.contains(p),
                              onTap: () => setSheet(() {
                                if (pages.contains(p)) {
                                  if (pages.length > 1) pages.remove(p);
                                } else {
                                  pages.add(p);
                                }
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: QzButton(
                              label: l10n.cancel,
                              kind: QzButtonKind.plain,
                              onPressed: () => Navigator.of(ctx).pop(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: QzButton(
                              label: l10n.save,
                              onPressed: () => Navigator.of(ctx).pop((
                                brightness: brightness.round(),
                                theme: theme,
                                rotate: rotate,
                                pages: [
                                  for (final p in pageOrder)
                                    if (pages.contains(p)) p,
                                ],
                              )),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
    if (picked == null || !context.mounted) return;
    final pagesChanged = picked.pages.join(',') != s.pages.join(',');
    final changes = <(String, String, String)>[];
    if (picked.brightness != s.brightness) {
      changes.add((
        l10n.deviceBrightness,
        '${s.brightness}%',
        '${picked.brightness}%',
      ));
    }
    if (picked.theme != s.theme) {
      changes.add((l10n.deviceTheme, s.theme, picked.theme));
    }
    if (picked.rotate != s.rotate) {
      changes.add((l10n.deviceRotate, '${s.rotate}°', '${picked.rotate}°'));
    }
    if (pagesChanged) {
      changes.add((
        l10n.devicePages,
        s.pages.join(', '),
        picked.pages.join(', '),
      ));
    }
    if (changes.isEmpty) {
      showQzToast(context, l10n.configNoChanges);
      return;
    }
    if (!await _confirmReview(context, changes) || !context.mounted) return;
    final client = ref.read(deviceClientProvider);
    if (client == null) return;
    final err = await client.setScreen(
      brightness: picked.brightness != s.brightness ? picked.brightness : null,
      theme: picked.theme != s.theme ? picked.theme : null,
      rotate: picked.rotate != s.rotate ? picked.rotate : null,
      pages: pagesChanged ? picked.pages : null,
    );
    if (!context.mounted) return;
    if (err != null) {
      showQzToast(context, l10n.actionFailed(err), kind: QzToastKind.err);
      return;
    }
    final back = await client.screen();
    if (!context.mounted) return;
    var mismatch = false;
    if (back != null && back.supported) {
      mismatch =
          (picked.brightness != s.brightness &&
              back.brightness != picked.brightness) ||
          (picked.theme != s.theme && back.theme != picked.theme) ||
          (picked.rotate != s.rotate && back.rotate != picked.rotate) ||
          (pagesChanged && back.pages.join(',') != picked.pages.join(','));
    }
    if (mismatch) {
      await client.setScreen(
        brightness: picked.brightness != s.brightness ? s.brightness : null,
        theme: picked.theme != s.theme ? s.theme : null,
        rotate: picked.rotate != s.rotate ? s.rotate : null,
        pages: pagesChanged ? s.pages : null,
      );
      if (!context.mounted) return;
      ref.invalidate(deviceStatusProvider);
      showQzToast(context, l10n.deviceReadbackFailed, kind: QzToastKind.err);
      return;
    }
    showQzToast(context, l10n.actionDone, kind: QzToastKind.ok);
    ref.invalidate(deviceStatusProvider);
  }

  Future<void> _editFan(
    BuildContext context,
    WidgetRef ref,
    DeviceFan f,
  ) async {
    final l10n = AppL10n.of(context);
    var curve = FanCurve(
      startTemp: f.startTemp.clamp(0, 100),
      fullSpeedTemp: f.fullSpeedTemp.clamp(1, 120),
      startSpeed: f.startSpeed.clamp(FanCurve.minSpeed, 255),
      maxSpeed: f.maxSpeed.clamp(FanCurve.minSpeed, 255),
    );
    if (curve.fullSpeedTemp <= curve.startTemp) {
      curve = curve.copyWith(
        fullSpeedTemp: (curve.startTemp + 1).clamp(1, 120),
      );
    }
    if (curve.startSpeed > curve.maxSpeed) {
      curve = curve.copyWith(startSpeed: curve.maxSpeed);
    }
    var preset = FanCurve.presetOf(curve);
    final picked = await showQzSheet<FanCurve>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final t = QuartzTokens.of(ctx);
          final valid = curve.valid;
          final tempText = f.tempC > 0 ? f.tempC.toStringAsFixed(1) : '—';
          final pwmMax = f.pwmMax > 0 ? f.pwmMax : 255;
          void applyPreset(FanPreset p) {
            final presetCurve = FanCurve.presets[p];
            if (presetCurve == null) return;
            setSheet(() {
              curve = presetCurve;
              preset = p;
            });
          }

          void editCurve(FanCurve Function(FanCurve) fn) {
            setSheet(() {
              curve = fn(curve);
              preset = FanCurve.presetOf(curve);
            });
          }

          Widget slider(
            String label,
            double value,
            double min,
            double max,
            ValueChanged<double> onChanged, {
            String unit = '',
          }) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: QuartzType.label.copyWith(color: t.muted),
                    ),
                  ),
                  Text(
                    '${value.round()}$unit',
                    style: TextStyle(fontFamily: 'monospace', color: t.text),
                  ),
                ],
              ),
              QzSlider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                onChanged: onChanged,
              ),
              const SizedBox(height: 8),
            ],
          );

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.fanControl,
                    textAlign: TextAlign.center,
                    style: QuartzType.heroTitle.copyWith(color: t.text),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.fanCurrentStatus(pwmMax, f.pwm, tempText),
                    textAlign: TextAlign.center,
                    style: QuartzType.caption.copyWith(color: t.muted),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final p in const [
                        FanPreset.quiet,
                        FanPreset.balanced,
                        FanPreset.performance,
                      ])
                        QzChoiceChip(
                          label: _fanPresetName(l10n, p),
                          selected: preset == p,
                          onTap: () => applyPreset(p),
                        ),
                      if (preset == FanPreset.custom)
                        QzChoiceChip(
                          label: l10n.fanPresetCustom,
                          selected: true,
                          onTap: () {},
                        ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: QzButton(
                      label: l10n.fanRestoreDefault,
                      kind: QzButtonKind.ghost,
                      size: QzButtonSize.small,
                      onPressed: () => setSheet(() {
                        curve = FanCurve.factoryDefault;
                        preset = FanPreset.custom;
                      }),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _fanPresetDesc(l10n, preset),
                    style: QuartzType.caption.copyWith(
                      color: t.muted,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.fanCurvePreview,
                    style: QuartzType.label.copyWith(color: t.muted),
                  ),
                  const SizedBox(height: 4),
                  _FanCurveChart(curve: curve, tempC: f.tempC),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          curve.summary,
                          style: QuartzType.caption.copyWith(
                            color: t.faint,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      if (f.tempC > 0)
                        Text(
                          l10n.fanTempNow(tempText),
                          style: QuartzType.caption.copyWith(color: t.accent),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  slider(
                    l10n.deviceStartTemp,
                    curve.startTemp.toDouble(),
                    0,
                    60,
                    (v) => editCurve((c) => c.copyWith(startTemp: v.round())),
                    unit: ' °C',
                  ),
                  slider(
                    l10n.deviceFullSpeedTemp,
                    curve.fullSpeedTemp.toDouble(),
                    20,
                    100,
                    (v) =>
                        editCurve((c) => c.copyWith(fullSpeedTemp: v.round())),
                    unit: ' °C',
                  ),
                  slider(
                    l10n.deviceStartSpeed,
                    curve.startSpeed.toDouble(),
                    FanCurve.minSpeed.toDouble(),
                    255,
                    (v) => editCurve((c) => c.copyWith(startSpeed: v.round())),
                  ),
                  slider(
                    l10n.deviceMaxSpeed,
                    curve.maxSpeed.toDouble(),
                    FanCurve.minSpeed.toDouble(),
                    255,
                    (v) => editCurve((c) => c.copyWith(maxSpeed: v.round())),
                  ),
                  Text(
                    l10n.deviceFanMinInterlock,
                    style: QuartzType.caption.copyWith(
                      color: t.muted,
                      height: 1.45,
                    ),
                  ),
                  if (!valid)
                    Text(
                      l10n.deviceInvalidRange,
                      style: QuartzType.caption.copyWith(color: t.err),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: QzButton(
                          label: l10n.cancel,
                          kind: QzButtonKind.plain,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: QzButton(
                          label: l10n.save,
                          onPressed: valid
                              ? () => Navigator.of(ctx).pop(curve)
                              : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (picked == null || !context.mounted) return;
    final changes = <(String, String, String)>[];
    if (picked.startTemp != f.startTemp) {
      changes.add((
        l10n.deviceStartTemp,
        '${f.startTemp} °C',
        '${picked.startTemp} °C',
      ));
    }
    if (picked.fullSpeedTemp != f.fullSpeedTemp) {
      changes.add((
        l10n.deviceFullSpeedTemp,
        '${f.fullSpeedTemp} °C',
        '${picked.fullSpeedTemp} °C',
      ));
    }
    if (picked.startSpeed != f.startSpeed) {
      changes.add((
        l10n.deviceStartSpeed,
        '${f.startSpeed}',
        '${picked.startSpeed}',
      ));
    }
    if (picked.maxSpeed != f.maxSpeed) {
      changes.add((l10n.deviceMaxSpeed, '${f.maxSpeed}', '${picked.maxSpeed}'));
    }
    if (changes.isEmpty) {
      showQzToast(context, l10n.configNoChanges);
      return;
    }
    final t = QuartzTokens.of(context);
    final ok = await showQzSheet<bool>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.deviceReviewTitle,
            textAlign: TextAlign.center,
            style: QuartzType.heroTitle.copyWith(color: t.text),
          ),
          const SizedBox(height: 8),
          for (final (i, c) in changes.indexed)
            QzListRow(
              first: i == 0,
              title: c.$1,
              subtitle: '${c.$2} → ${c.$3}',
              showChevron: false,
            ),
          const SizedBox(height: 6),
          Text(
            l10n.fanReviewImpact,
            style: QuartzType.caption.copyWith(color: t.muted, height: 1.45),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: QzButton(
                  label: l10n.cancel,
                  kind: QzButtonKind.plain,
                  onPressed: () => Navigator.of(ctx).pop(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: QzButton(
                  label: l10n.confirm,
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final client = ref.read(deviceClientProvider);
    if (client == null) return;
    final err = await client.setFan(
      startTemp: picked.startTemp != f.startTemp ? picked.startTemp : null,
      fullSpeedTemp: picked.fullSpeedTemp != f.fullSpeedTemp
          ? picked.fullSpeedTemp
          : null,
      startSpeed: picked.startSpeed != f.startSpeed ? picked.startSpeed : null,
      maxSpeed: picked.maxSpeed != f.maxSpeed ? picked.maxSpeed : null,
    );
    if (!context.mounted) return;
    if (err != null) {
      showQzToast(context, l10n.actionFailed(err), kind: QzToastKind.err);
      return;
    }
    final back = await client.fan();
    if (!context.mounted) return;
    var mismatch = false;
    if (back != null && back.supported) {
      mismatch =
          (picked.startTemp != f.startTemp &&
              back.startTemp != picked.startTemp) ||
          (picked.fullSpeedTemp != f.fullSpeedTemp &&
              back.fullSpeedTemp != picked.fullSpeedTemp) ||
          (picked.startSpeed != f.startSpeed &&
              back.startSpeed != picked.startSpeed) ||
          (picked.maxSpeed != f.maxSpeed && back.maxSpeed != picked.maxSpeed);
    }
    if (mismatch) {
      await client.setFan(
        startTemp: picked.startTemp != f.startTemp ? f.startTemp : null,
        fullSpeedTemp: picked.fullSpeedTemp != f.fullSpeedTemp
            ? f.fullSpeedTemp
            : null,
        startSpeed: picked.startSpeed != f.startSpeed ? f.startSpeed : null,
        maxSpeed: picked.maxSpeed != f.maxSpeed ? f.maxSpeed : null,
      );
      if (!context.mounted) return;
      ref.invalidate(deviceStatusProvider);
      showQzToast(context, l10n.deviceReadbackFailed, kind: QzToastKind.err);
      return;
    }
    showQzToast(context, l10n.actionDone, kind: QzToastKind.ok);
    ref.invalidate(deviceStatusProvider);
  }

  Future<void> _editCpufreq(
    BuildContext context,
    WidgetRef ref,
    DeviceCpufreq c,
  ) async {
    final l10n = AppL10n.of(context);
    final values = c.available.isEmpty
        ? [if (c.governor.isNotEmpty) c.governor]
        : c.available;
    var governor = values.contains(c.governor)
        ? c.governor
        : (values.isEmpty ? c.governor : values.first);
    final picked = await showQzSheet<String>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final t = QuartzTokens.of(ctx);
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.cpuFrequency,
                  textAlign: TextAlign.center,
                  style: QuartzType.heroTitle.copyWith(color: t.text),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.deviceGovernor,
                  style: QuartzType.label.copyWith(color: t.muted),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final g in values)
                      QzChoiceChip(
                        label: g,
                        selected: governor == g,
                        onTap: () => setSheet(() => governor = g),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: QzButton(
                        label: l10n.cancel,
                        kind: QzButtonKind.plain,
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: QzButton(
                        label: l10n.save,
                        onPressed: () => Navigator.of(ctx).pop(governor),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    if (picked == null || picked == c.governor || !context.mounted) return;
    if (!await _confirmReview(context, [
          (l10n.deviceGovernor, c.governor, picked),
        ]) ||
        !context.mounted) {
      return;
    }
    final client = ref.read(deviceClientProvider);
    if (client == null) return;
    final err = await client.setCpufreq(governor: picked);
    if (!context.mounted) return;
    if (err != null) {
      showQzToast(context, l10n.actionFailed(err), kind: QzToastKind.err);
      return;
    }
    final back = await client.cpufreq();
    if (!context.mounted) return;
    if (back != null && back.supported && back.governor != picked) {
      await client.setCpufreq(governor: c.governor);
      if (!context.mounted) return;
      ref.invalidate(deviceStatusProvider);
      showQzToast(context, l10n.deviceReadbackFailed, kind: QzToastKind.err);
      return;
    }
    showQzToast(context, l10n.actionDone, kind: QzToastKind.ok);
    ref.invalidate(deviceStatusProvider);
  }
}

class _FanCurveChart extends StatelessWidget {
  const _FanCurveChart({required this.curve, required this.tempC});

  final FanCurve curve;
  final double tempC;

  @override
  Widget build(BuildContext context) {
    final t = QuartzTokens.of(context);
    return Semantics(
      label: '${curve.summary} PWM',
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          color: t.well,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: t.border),
        ),
        padding: const EdgeInsets.fromLTRB(4, 8, 8, 4),
        child: CustomPaint(
          size: Size.infinite,
          painter: _FanCurvePainter(
            curve: curve,
            tempC: tempC,
            accent: t.accent,
            text: t.muted,
            grid: t.borderStrong,
            tempColor: t.warn,
          ),
        ),
      ),
    );
  }
}

class _FanCurvePainter extends CustomPainter {
  _FanCurvePainter({
    required this.curve,
    required this.tempC,
    required this.accent,
    required this.text,
    required this.grid,
    required this.tempColor,
  });

  final FanCurve curve;
  final double tempC;
  final Color accent;
  final Color text;
  final Color grid;
  final Color tempColor;

  static const _minT = 10.0;
  static const _maxT = 95.0;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 30.0;
    const bottom = 18.0;
    const top = 6.0;
    const right = 8.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    if (w <= 0 || h <= 0) return;

    double xFor(double temp) => left + (temp - _minT) / (_maxT - _minT) * w;
    double yFor(double pwm) => top + h - (pwm.clamp(0, 255) / 255.0) * h;

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    final labelStyle = TextStyle(fontSize: 9, color: text);
    for (final pwm in [0, 64, 128, 192, 255]) {
      final y = yFor(pwm.toDouble());
      canvas.drawLine(Offset(left, y), Offset(left + w, y), gridPaint);
      _text(canvas, '$pwm', Offset(2, y - 5), labelStyle);
    }
    for (final temp in [20, 40, 60, 80]) {
      final x = xFor(temp.toDouble());
      canvas.drawLine(Offset(x, top), Offset(x, top + h), gridPaint);
      _text(canvas, '$temp°', Offset(x - 9, size.height - 14), labelStyle);
    }

    final path = Path();
    const steps = 40;
    for (var i = 0; i <= steps; i++) {
      final temp = _minT + (_maxT - _minT) * i / steps;
      final p = Offset(xFor(temp), yFor(curve.pwmAt(temp)));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    final fill = Path.from(path)
      ..lineTo(xFor(_maxT), yFor(0))
      ..lineTo(xFor(_minT), yFor(0))
      ..close();
    canvas.drawPath(fill, Paint()..color = accent.withValues(alpha: .12));
    canvas.drawPath(
      path,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    if (tempC > 0) {
      final clamped = tempC.clamp(_minT, _maxT);
      final x = xFor(clamped);
      final y = yFor(curve.pwmAt(clamped));
      final line = Paint()
        ..color = tempColor
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(x, top), Offset(x, top + h), line);
      canvas.drawCircle(Offset(x, y), 4, Paint()..color = tempColor);
      canvas.drawCircle(
        Offset(x, y),
        2,
        Paint()..color = const Color(0xFFFFFFFF),
      );
      final label = '${tempC.toStringAsFixed(0)}°C';
      final tp = _layout(label, labelStyle.copyWith(color: tempColor));
      final lx = (x + 4 + tp.width > left + w) ? x - tp.width - 4 : x + 4;
      tp.paint(canvas, Offset(lx, top + 1));
    }
  }

  TextPainter _layout(String s, TextStyle style) => TextPainter(
    text: TextSpan(text: s, style: style),
    textDirection: TextDirection.ltr,
  )..layout();

  void _text(Canvas canvas, String s, Offset offset, TextStyle style) {
    _layout(s, style).paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _FanCurvePainter old) =>
      old.curve != curve ||
      old.tempC != tempC ||
      old.accent != accent ||
      old.text != text ||
      old.grid != grid ||
      old.tempColor != tempColor;
}
