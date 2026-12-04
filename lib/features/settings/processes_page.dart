// M5 只读进程表。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/processes.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/quartz.dart';

class ProcessesPage extends ConsumerStatefulWidget {
  const ProcessesPage({super.key});

  @override
  ConsumerState<ProcessesPage> createState() => _ProcessesPageState();
}

class _ProcessesPageState extends ConsumerState<ProcessesPage> {
  bool _loading = true;
  String _error = '';
  ProcessList? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final client = ref.read(processesClientProvider);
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
      final r = await client.list();
      if (!mounted) return;
      setState(() => _data = r);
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
    final list = _data?.processes ?? const <ProcessInfo>[];
    return Scaffold(
      appBar: QzAppBar(
        title: Text(
          l10n.processesTitle,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        actions: [
          QzHeaderAction(label: l10n.retry, onTap: _loading ? null : _load),
        ],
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
          : list.isEmpty
          ? Center(
              child: Text(
                l10n.processesEmpty,
                style: QuartzType.caption.copyWith(color: t.faint),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              itemCount: list.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      l10n.processesCount(list.length),
                      style: QuartzType.caption.copyWith(color: t.faint),
                    ),
                  );
                }
                final p = list[i - 1];
                return QzListRow(
                  first: i == 1,
                  compact: true,
                  showChevron: false,
                  title: p.command.isEmpty ? '[${p.pid}]' : p.command,
                  subtitle:
                      'PID ${p.pid} · ${p.user} · ${p.state} · '
                      '${p.vszKb} KB',
                );
              },
            ),
    );
  }
}
