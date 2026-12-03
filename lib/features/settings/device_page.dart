// Phase 2 M1：设备只读状态（屏幕 / 风扇 / CPU 频率）。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/device.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/quartz.dart';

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
            if (s.fan?.supported == true) _fan(context, l10n, s.fan!),
            if (s.cpufreq?.supported == true)
              _cpufreq(context, l10n, s.cpufreq!),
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
        onTap: () => _editBrightness(context, ref, s),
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

  Widget _fan(BuildContext context, AppL10n l10n, DeviceFan f) {
    final temp = f.tempC > 0 ? '${f.tempC.toStringAsFixed(1)} °C' : '—';
    final pwm = f.pwmMax > 0 ? '${f.pwm} / ${f.pwmMax}' : '${f.pwm}';
    final curve = (f.startTemp > 0 || f.fullSpeedTemp > 0)
        ? '${f.startTemp} °C → ${f.fullSpeedTemp} °C'
        : '—';
    final speed = (f.startSpeed > 0 || f.maxSpeed > 0)
        ? '${f.startSpeed} / ${f.maxSpeed}'
        : '—';
    return QuartzCard(
      title: l10n.fanControl,
      child: Column(
        children: [
          KvRow(
            l10n.deviceEnabled,
            f.enabled ? l10n.yesLabel : l10n.noLabel,
            first: true,
          ),
          KvRow(l10n.tempLabel, temp),
          KvRow(l10n.devicePwm, pwm),
          KvRow(l10n.deviceCurve, curve),
          KvRow(l10n.deviceSpeed, speed),
          KvRow(l10n.deviceHysteresis, '${f.hysteresis} °C'),
          KvRow(l10n.deviceInterval, l10n.deviceSeconds(f.interval)),
        ],
      ),
    );
  }

  Widget _cpufreq(BuildContext context, AppL10n l10n, DeviceCpufreq c) {
    String mhz(int khz) =>
        khz > 0 ? '${(khz / 1000).toStringAsFixed(0)} MHz' : '—';
    return QuartzCard(
      title: l10n.cpuFrequency,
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

  Future<void> _editBrightness(
    BuildContext context,
    WidgetRef ref,
    DeviceScreen s,
  ) async {
    final l10n = AppL10n.of(context);
    var value = s.brightness.clamp(10, 100).toDouble();
    final picked = await showQzSheet<int>(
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
                  l10n.deviceBrightness,
                  textAlign: TextAlign.center,
                  style: QuartzType.heroTitle.copyWith(color: t.text),
                ),
                const SizedBox(height: 8),
                Text(
                  '${value.round()}%',
                  textAlign: TextAlign.center,
                  style: QuartzType.metric.copyWith(color: t.accent),
                ),
                const SizedBox(height: 8),
                QzSlider(
                  value: value,
                  min: 10,
                  max: 100,
                  onChanged: (v) => setSheet(() => value = v),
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
                        onPressed: () => Navigator.of(ctx).pop(value.round()),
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
    if (picked == null || picked == s.brightness || !context.mounted) return;
    final client = ref.read(deviceClientProvider);
    if (client == null) return;
    final err = await client.setScreenBrightness(picked);
    if (!context.mounted) return;
    showQzToast(
      context,
      err == null ? l10n.actionDone : l10n.actionFailed(err),
      kind: err == null ? QzToastKind.ok : QzToastKind.err,
    );
    if (err == null) ref.invalidate(deviceStatusProvider);
  }
}
