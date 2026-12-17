// 蜂窝锁定确认条（设计草稿 §13.1）：90s 倒计时 + 蜂窝健康检查；超时/失联自动回滚。
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/quartz.dart';

enum CellularLockOutcome {
  confirmed,
  rolledBack,
  autoRolledBack,
  healthRolledBack,
}

Future<CellularLockOutcome> showCellularLockGuard(
  BuildContext context, {
  required Future<void> Function() rollback,
  required Future<void> Function() refreshHealth,
  required bool Function() healthy,
  int timeoutSeconds = 90,
  int graceSeconds = 8,
}) async {
  final r = await showQzSheet<CellularLockOutcome>(
    context,
    dismissible: false,
    builder: (_) => _LockGuardSheet(
      rollback: rollback,
      refreshHealth: refreshHealth,
      healthy: healthy,
      timeoutSeconds: timeoutSeconds,
      graceSeconds: graceSeconds,
    ),
  );
  return r ?? CellularLockOutcome.autoRolledBack;
}

class _LockGuardSheet extends StatefulWidget {
  const _LockGuardSheet({
    required this.rollback,
    required this.refreshHealth,
    required this.healthy,
    required this.timeoutSeconds,
    required this.graceSeconds,
  });

  final Future<void> Function() rollback;
  final Future<void> Function() refreshHealth;
  final bool Function() healthy;
  final int timeoutSeconds;
  final int graceSeconds;

  @override
  State<_LockGuardSheet> createState() => _LockGuardSheetState();
}

class _LockGuardSheetState extends State<_LockGuardSheet> {
  late int _left = widget.timeoutSeconds;
  int _elapsed = 0;
  bool _busy = false;
  bool _healthBad = false;
  bool _checking = false;
  Timer? _tick;
  Timer? _health;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _busy) return;
      setState(() => _left--);
      if (_left <= 0) _doRollback(CellularLockOutcome.autoRolledBack);
    });
    _health = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (!mounted || _busy || _checking) return;
      _checking = true;
      try {
        await widget.refreshHealth();
        if (!mounted || _busy) return;
        _elapsed += 2;
        final ok = widget.healthy();
        setState(() => _healthBad = !ok);
        if (!ok && _elapsed >= widget.graceSeconds) {
          await _doRollback(CellularLockOutcome.healthRolledBack);
        }
      } finally {
        _checking = false;
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _health?.cancel();
    super.dispose();
  }

  Future<void> _doRollback(CellularLockOutcome outcome) async {
    if (_busy) return;
    _tick?.cancel();
    _health?.cancel();
    setState(() => _busy = true);
    try {
      await widget.rollback();
    } catch (_) {
      // 回滚调用失败也关闭确认条，由调用方 toast/刷新展示当前状态
    }
    if (mounted) Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.lockGuardTitle,
            textAlign: TextAlign.center,
            style: QuartzType.heroTitle.copyWith(color: t.text),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.lockGuardCountdown(_left < 0 ? 0 : _left),
            textAlign: TextAlign.center,
            style: QuartzType.metric.copyWith(color: t.accent),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.lockGuardBody(widget.timeoutSeconds),
            textAlign: TextAlign.center,
            style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: t.well,
              borderRadius: BorderRadius.circular(QuartzRadii.sm),
              border: Border.all(color: t.border),
            ),
            child: Row(
              children: [
                StatusDot(_healthBad ? DotKind.warn : DotKind.ok),
                Expanded(
                  child: Text(
                    _healthBad
                        ? l10n.lockGuardHealthBad
                        : l10n.lockGuardHealthOk,
                    style: QuartzType.caption.copyWith(
                      color: _healthBad ? t.warn : t.muted,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: QzButton(
                  label: l10n.lockGuardRollback,
                  kind: QzButtonKind.danger,
                  onPressed: _busy
                      ? null
                      : () => _doRollback(CellularLockOutcome.rolledBack),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: QzButton(
                  label: l10n.lockGuardKeep,
                  onPressed: _busy
                      ? null
                      : () =>
                            Navigator.of(context)
                                .pop(CellularLockOutcome.confirmed),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
