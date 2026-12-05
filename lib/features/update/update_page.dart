// App 自更新页（WP-19）：检查 GitHub Release、下载 APK、校验并拉起系统安装器。
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/github.dart';
import '../../core/theme.dart';
import '../../format.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import 'update_error.dart';
import 'update_service.dart';

class UpdatePage extends ConsumerStatefulWidget {
  const UpdatePage({super.key});

  @override
  ConsumerState<UpdatePage> createState() => _UpdatePageState();
}

class _UpdatePageState extends ConsumerState<UpdatePage>
    with WidgetsBindingObserver {
  final TextEditingController _apiCtrl = TextEditingController();
  final TextEditingController _mirrorCtrl = TextEditingController();

  bool _downloading = false;
  double _progress = 0;
  CancelToken? _cancel;
  String? _error;
  String? _downloadedPath;
  bool _needPermission = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final prefs = ref.read(prefsProvider);
    _apiCtrl.text = prefs.getString(UpdateSettings.apiBaseKey) ?? '';
    _mirrorCtrl.text = prefs.getString(UpdateSettings.mirrorKey) ?? '';
    _checkPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancel?.cancel();
    _apiCtrl.dispose();
    _mirrorCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkPermission();
  }

  Future<void> _checkPermission() async {
    final ok = await ref.read(updateServiceProvider).canInstall();
    if (!mounted) return;
    setState(() => _needPermission = !ok);
  }

  Future<void> _refresh() async {
    setState(() => _error = null);
    await ref.read(appUpdateControllerProvider.notifier).refresh(force: true);
  }

  Future<void> _openGithub(AppUpdateCheck check) async {
    final url = check.release.htmlUrl;
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openInstallSettings() async {
    try {
      await ref.read(updateServiceProvider).openInstallSettings();
    } catch (e) {
      if (!mounted) return;
      final l10n = AppL10n.of(context);
      setState(() => _error = updateErrorText(l10n, e));
    }
  }

  Future<void> _download(AppUpdateCheck check) async {
    final l10n = AppL10n.of(context);
    final service = ref.read(updateServiceProvider);
    final ok = await service.canInstall();
    if (!mounted) return;
    if (!ok) {
      setState(() => _needPermission = true);
      return;
    }
    setState(() {
      _needPermission = false;
      _downloading = true;
      _progress = 0;
      _error = null;
      _downloadedPath = null;
    });
    final cancel = CancelToken();
    _cancel = cancel;
    try {
      final path = await service.downloadApk(
        check,
        cancelToken: cancel,
        onProgress: (received, total) {
          if (!mounted) return;
          final pct = total > 0 ? received / total : 0.0;
          if ((pct - _progress).abs() >= 0.01 || pct >= 1) {
            setState(() => _progress = pct);
          }
        },
      );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadedPath = path;
      });
      await service.install(path);
      if (!mounted) return;
      showQzToast(context, l10n.appUpdateInstalling, kind: QzToastKind.info);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        if (e is! UpdateException || e.code != 'cancelled') {
          _error = updateErrorText(l10n, e);
        }
      });
    } finally {
      if (mounted) setState(() => _downloading = false);
      _cancel = null;
    }
  }

  Future<void> _install(String path) async {
    final l10n = AppL10n.of(context);
    try {
      await ref.read(updateServiceProvider).install(path);
      if (!mounted) return;
      showQzToast(context, l10n.appUpdateInstalling, kind: QzToastKind.info);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = updateErrorText(l10n, e));
    }
  }

  Future<void> _saveSettings() async {
    final l10n = AppL10n.of(context);
    await UpdateSettings.save(
      ref.read(prefsProvider),
      apiBase: _apiCtrl.text,
      mirror: _mirrorCtrl.text,
    );
    ref.invalidate(githubClientProvider);
    await ref.read(appUpdateControllerProvider.notifier).refresh(force: true);
    if (!mounted) return;
    showQzToast(context, l10n.appUpdateSaved, kind: QzToastKind.ok);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final async = ref.watch(appUpdateControllerProvider);
    return Scaffold(
      appBar: QzAppBar(titleText: l10n.appUpdateTitle),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          ...async.when(
            loading: () => [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: QzSpinner(size: 22)),
              ),
            ],
            error: (e, _) => [
              InfoBanner(
                title: l10n.appUpdateFailed,
                body: updateErrorText(l10n, e),
                kind: DotKind.err,
              ),
              QzButton(
                label: l10n.retry,
                kind: QzButtonKind.plain,
                onPressed: _refresh,
                expand: true,
              ),
            ],
            data: (check) => _buildData(check, l10n),
          ),
          ..._advanced(l10n),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  List<Widget> _buildData(AppUpdateCheck check, AppL10n l10n) {
    final t = QuartzTokens.of(context);
    final release = check.release;
    final latest = release.tag.isEmpty ? '—' : release.tag;
    final chip = check.updateAvailable
        ? QzChip(l10n.appUpdateAvailable, kind: QzChipKind.warn)
        : check.ahead
        ? QzChip(l10n.appUpdateAheadShort, kind: QzChipKind.muted)
        : check.upToDate
        ? QzChip(l10n.appUpdateUpToDate, kind: QzChipKind.native)
        : null;

    return [
      QuartzCard(
        title: l10n.appUpdateVersionTitle,
        trailing: chip,
        child: Column(
          children: [
            KvRow(
              l10n.appUpdateCurrent,
              '${check.currentVersion} (${check.currentBuild})',
              first: true,
            ),
            KvRow(l10n.appUpdateLatest, latest),
            if (release.publishedAt.isNotEmpty)
              KvRow(l10n.appUpdatePublished, _fmtDate(release.publishedAt)),
            if (check.asset != null)
              KvRow(l10n.appUpdateSize, formatBytes(check.asset!.size)),
          ],
        ),
      ),
      if (check.stale)
        InfoBanner(
          title: l10n.appUpdateCachedTitle,
          body: l10n.appUpdateCachedBody,
          kind: DotKind.off,
        ),
      if (check.ahead)
        InfoBanner(
          title: l10n.appUpdateAheadShort,
          body: l10n.appUpdateAheadBody,
          kind: DotKind.off,
        ),
      if (check.updateAvailable) ...[
        if (release.body.isNotEmpty)
          QuartzCard(
            title: l10n.appUpdateNotes,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: SingleChildScrollView(
                child: SelectableText(
                  release.body,
                  style: QuartzType.caption.copyWith(color: t.text),
                ),
              ),
            ),
          ),
        if (check.asset == null)
          InfoBanner(
            title: l10n.appUpdateNoAssetTitle,
            body: l10n.updateErrNoAsset,
            kind: DotKind.warn,
          ),
        if (_needPermission)
          InfoBanner(
            title: l10n.appUpdatePermissionTitle,
            body: l10n.appUpdatePermissionBody,
            kind: DotKind.warn,
          ),
      ],
      if (_error != null)
        InfoBanner(
          title: l10n.appUpdateFailed,
          body: _error!,
          kind: DotKind.err,
        ),
      if (_downloading) _progressCard(l10n),
      const SizedBox(height: 4),
      if (check.updateAvailable && check.asset != null && !_downloading) ...[
        if (_needPermission)
          QzButton(
            label: l10n.appUpdateOpenSettings,
            kind: QzButtonKind.plain,
            onPressed: _openInstallSettings,
            expand: true,
          )
        else
          QzButton(
            label: _downloadedPath == null
                ? l10n.appUpdateDownload
                : l10n.appUpdateInstallAgain,
            kind: QzButtonKind.primary,
            icon: QzIcons.download,
            onPressed: _downloadedPath == null
                ? () => _download(check)
                : () => _install(_downloadedPath!),
            expand: true,
          ),
        const SizedBox(height: 8),
      ],
      Row(
        children: [
          Expanded(
            child: QzButton(
              label: l10n.appUpdateCheck,
              kind: QzButtonKind.plain,
              onPressed: _refresh,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: QzButton(
              label: l10n.appUpdateOpenGithub,
              kind: QzButtonKind.ghost,
              onPressed: () => _openGithub(check),
            ),
          ),
        ],
      ),
    ];
  }

  Widget _progressCard(AppL10n l10n) {
    final t = QuartzTokens.of(context);
    return QuartzCard(
      title: l10n.appUpdateDownloadingTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QzBar(pct: _progress),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '${(_progress * 100).round()}%',
                style: QuartzType.caption.copyWith(color: t.muted),
              ),
              const Spacer(),
              QzButton(
                label: l10n.cancel,
                kind: QzButtonKind.ghost,
                size: QzButtonSize.small,
                onPressed: () {
                  _cancel?.cancel();
                  setState(() => _downloading = false);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _advanced(AppL10n l10n) {
    return [
      const SizedBox(height: 6),
      QuartzCard(
        title: l10n.appUpdateAdvanced,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.appUpdateAdvancedHint,
              style: QuartzType.caption.copyWith(
                color: QuartzTokens.of(context).muted,
              ),
            ),
            const SizedBox(height: 10),
            QzField(
              controller: _apiCtrl,
              label: l10n.appUpdateApiBase,
              hint: kGithubApiBase,
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 10),
            QzField(
              controller: _mirrorCtrl,
              label: l10n.appUpdateMirror,
              hint: 'https://gh-proxy.example/',
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 12),
            QzButton(
              label: l10n.appUpdateSave,
              kind: QzButtonKind.plain,
              onPressed: _saveSettings,
              expand: true,
            ),
          ],
        ),
      ),
    ];
  }

  String _fmtDate(String raw) {
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    final l = d.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
  }
}
