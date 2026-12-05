// M5b 只读固件状态 + WP-19 固件更新检测（GitHub Release）。
//
// 升级动作不在 App 内执行：检测结果只用于展示，按钮引导到路由器 LuCI
// 「系统 → QuartzWrt 更新」（签名 OTA）。
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/firmware.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import '../update/update_error.dart';
import '../update/update_service.dart';

class FirmwarePage extends ConsumerStatefulWidget {
  const FirmwarePage({super.key});

  @override
  ConsumerState<FirmwarePage> createState() => _FirmwarePageState();
}

class _FirmwarePageState extends ConsumerState<FirmwarePage> {
  bool _loading = true;
  String _error = '';
  FirmwareInfo? _info;

  bool _checking = false;
  FirmwareUpdateCheck? _update;
  String? _updateError;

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
      if (i.description.isNotEmpty) _checkUpdate();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _checkUpdate({bool force = false}) async {
    final info = _info;
    if (info == null || info.description.isEmpty) return;
    setState(() {
      _checking = true;
      _updateError = null;
    });
    try {
      final r = await ref
          .read(updateServiceProvider)
          .checkFirmware(info.description, force: force);
      if (!mounted) return;
      setState(() => _update = r);
    } catch (e) {
      if (!mounted) return;
      setState(() => _updateError = updateErrorText(AppL10n.of(context), e));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  String _luciUrl() {
    final router = ref.read(activeRouterProvider);
    final host = (router?.host.isNotEmpty ?? false)
        ? router!.host
        : '192.168.1.1';
    final port = router?.port ?? 443;
    return 'https://$host:$port/cgi-bin/luci/admin/system/quartz-update';
  }

  Future<void> _openLuci() async {
    final uri = Uri.tryParse(_luciUrl());
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _copyLuci() async {
    await Clipboard.setData(ClipboardData(text: _luciUrl()));
    if (!mounted) return;
    showQzToast(
      context,
      AppL10n.of(context).fwUpdateUrlCopied,
      kind: QzToastKind.ok,
    );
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
                _updateCard(l10n),
                const SizedBox(height: 8),
              ],
            ),
    );
  }

  Widget _updateCard(AppL10n l10n) {
    final t = QuartzTokens.of(context);
    final u = _update;
    final chip = u == null
        ? null
        : u.updateAvailable
        ? QzChip(l10n.fwUpdateAvailable, kind: QzChipKind.warn)
        : u.ahead
        ? QzChip(l10n.fwUpdateAheadShort, kind: QzChipKind.muted)
        : u.upToDate
        ? QzChip(l10n.fwUpdateUpToDate, kind: QzChipKind.native)
        : QzChip(l10n.fwUpdateDevShort, kind: QzChipKind.muted);

    return QuartzCard(
      title: l10n.fwUpdateTitle,
      trailing: chip,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_checking)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const QzSpinner(size: 16, stroke: 2),
                  const SizedBox(width: 10),
                  Text(
                    l10n.fwUpdateChecking,
                    style: QuartzType.caption.copyWith(color: t.muted),
                  ),
                ],
              ),
            )
          else if (_updateError != null)
            InfoBanner(
              title: l10n.fwUpdateFailed,
              body: _updateError!,
              kind: DotKind.err,
            )
          else if (u != null) ...[
            KvRow(
              l10n.fwUpdateCurrent,
              u.currentBuildId.isEmpty ? '—' : u.currentBuildId,
              first: true,
            ),
            KvRow(l10n.fwUpdateLatest, u.release.tag),
            if (u.release.publishedAt.isNotEmpty)
              KvRow(l10n.appUpdatePublished, _fmtDate(u.release.publishedAt)),
            if (u.stale)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.appUpdateCachedBody,
                  style: QuartzType.caption.copyWith(color: t.faint),
                ),
              ),
            if (u.updateAvailable && u.release.body.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                l10n.appUpdateNotes,
                style: QuartzType.caption.copyWith(color: t.muted),
              ),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: SingleChildScrollView(
                  child: SelectableText(
                    u.release.body,
                    style: QuartzType.caption.copyWith(color: t.text),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: QzButton(
                    label: l10n.fwUpdateOpenLuci,
                    kind: QzButtonKind.primary,
                    onPressed: _openLuci,
                  ),
                ),
                const SizedBox(width: 10),
                QzButton(
                  label: l10n.copy,
                  kind: QzButtonKind.ghost,
                  size: QzButtonSize.small,
                  onPressed: _copyLuci,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.fwUpdateGuide,
              style: QuartzType.caption.copyWith(color: t.muted),
            ),
          ] else
            Text(
              l10n.fwUpdateHint,
              style: QuartzType.caption.copyWith(color: t.muted),
            ),
          const SizedBox(height: 10),
          QzButton(
            label: _checking ? l10n.fwUpdateChecking : l10n.fwUpdateCheck,
            kind: QzButtonKind.plain,
            onPressed: _checking ? null : () => _checkUpdate(force: true),
            expand: true,
          ),
        ],
      ),
    );
  }

  String _fmtDate(String raw) {
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    final l = d.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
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
