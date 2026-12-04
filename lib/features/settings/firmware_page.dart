// M5b 只读固件状态。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/firmware.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/quartz.dart';

class FirmwarePage extends ConsumerStatefulWidget {
  const FirmwarePage({super.key});

  @override
  ConsumerState<FirmwarePage> createState() => _FirmwarePageState();
}

class _FirmwarePageState extends ConsumerState<FirmwarePage> {
  bool _loading = true;
  String _error = '';
  FirmwareInfo? _info;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final client = ref.read(firmwareClientProvider);
    if (client == null) {
      setState(() {
        _loading = false;
        _error = 'no client';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final i = await client.status();
      if (!mounted) return;
      setState(() => _info = i);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final i = _info;
    return Scaffold(
      appBar: QzAppBar(
        title: Text(
          l10n.firmwareTitle,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: _loading
          ? const Center(child: QzSpinner(size: 22))
          : _error.isNotEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: InfoBanner(
                title: l10n.configLoadFailedTitle,
                body: l10n.errConnect,
              ),
            )
          : i == null || i.description.isEmpty
          ? Center(
              child: Text(
                l10n.firmwareNoData,
                style: QuartzType.caption.copyWith(color: t.faint),
              ),
            )
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                QuartzCard(
                  title: l10n.firmwareTitle,
                  child: Column(
                    children: [
                      _wide(
                        l10n.firmwareDescription,
                        i.description,
                        first: true,
                      ),
                      KvRow(l10n.firmwareDistribution, i.distribution),
                      KvRow(l10n.firmwareRelease, i.release),
                      KvRow(l10n.firmwareRevision, i.revision),
                      KvRow(l10n.firmwareTarget, i.target),
                      _wide(l10n.firmwareOtaUrl, i.otaUrl),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _wide(String label, String value, {bool first = false}) {
    final t = QuartzTokens.of(context);
    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : 6, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: QuartzType.caption.copyWith(color: t.muted)),
          const SizedBox(height: 2),
          SelectableText(
            value.isEmpty ? '—' : value,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 11.5,
              height: 1.45,
              color: t.text,
            ),
          ),
        ],
      ),
    );
  }
}
