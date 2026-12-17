// M5b 只读固件状态 + 签名 OTA 清单检查（与设备升级器同源）。
//
// 数据面：
// - `firmware.status`：本机固件信息；
// - `firmware.ota_check`：调用路由器 `/usr/sbin/quartz-ota-update --check`
//   （per-device 清单 + usign 验签 + 版本比较），返回三态 current/available/error。
// 升级动作不在 App 内执行：按钮引导到路由器 LuCI「系统 → QuartzWrt 更新」。
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/config.dart';
import '../../api/firmware.dart';
import '../../api/models.dart';
import '../../core/theme.dart';
import '../../format.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';
import '../router/wireless_model.dart';

class FirmwarePage extends ConsumerStatefulWidget {
  const FirmwarePage({super.key});

  @override
  ConsumerState<FirmwarePage> createState() => _FirmwarePageState();
}

class _FirmwarePageState extends ConsumerState<FirmwarePage> {
  bool _loading = true;
  String _error = '';
  FirmwareInfo? _info;

  bool _otaBusy = false;
  FirmwareOtaStatus? _ota;
  FirmwareOtaStatus? _cachedOta;
  DateTime? _cachedAt;
  String? _otaError;
  bool _regBusy = false;
  List<({String title, bool ok, String detail})> _regChecks = const [];

  static const _cacheTtl = Duration(hours: 6);

  @override
  void initState() {
    super.initState();
    _load();
  }

  SharedPreferences? _prefs() {
    try {
      return ref.read(prefsProvider);
    } catch (_) {
      return null;
    }
  }

  String _cacheKey() {
    final r = ref.read(activeRouterProvider);
    return 'qz.firmware.ota.${r?.id ?? 'default'}';
  }

  FirmwareOtaStatus? _readCache(SharedPreferences? prefs) {
    final raw = prefs?.getString(_cacheKey());
    if (raw == null || raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw);
      if (j is! Map) return null;
      final at = (j['at'] as num?)?.toInt();
      final r = j['raw'];
      if (r is! Map) return null;
      _cachedAt = at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
      return FirmwareOtaStatus.fromJson(Map<String, dynamic>.from(r));
    } catch (_) {
      return null;
    }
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
      final cached = _readCache(_prefs());
      final now = DateTime.now();
      final fresh =
          cached != null &&
          _cachedAt != null &&
          now.difference(_cachedAt!).abs() < _cacheTtl &&
          !cached.isError;
      setState(() {
        _info = i;
        _loading = false;
        _cachedOta = cached;
        if (fresh) {
          _ota = cached;
          _otaError = null;
        }
      });
      if (!fresh && i.description.isNotEmpty) {
        await _checkOta();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _checkOta() async {
    final client = ref.read(firmwareClientProvider);
    if (client == null) return;
    setState(() {
      _otaBusy = true;
      _otaError = null;
    });
    FirmwareOtaStatus st;
    try {
      st = await client.otaCheck();
    } catch (e) {
      st = FirmwareOtaStatus.failure(e.toString());
    }
    if (!mounted) return;
    final l10n = AppL10n.of(context);
    setState(() {
      _otaBusy = false;
      _ota = st;
      _otaError = st.isError
          ? (st.log.isNotEmpty ? st.log : l10n.fwUpdateFailed)
          : null;
      if (!st.isError) {
        _cachedOta = st;
        _cachedAt = DateTime.now();
      }
    });
    if (st.isAvailable) {
      await _captureBaseline(st);
    }
    if (!st.isError) {
      final prefs = _prefs();
      if (prefs != null) {
        await prefs.setString(
          _cacheKey(),
          jsonEncode({
            'at': DateTime.now().millisecondsSinceEpoch,
            'raw': st.toJson(),
          }),
        );
      }
    }
  }

  String _baselineKey() {
    final r = ref.read(activeRouterProvider);
    return 'qz.fw.baseline.${r?.id ?? 'default'}';
  }

  Map<String, dynamic>? _readBaseline() {
    final prefs = _prefs();
    final raw = prefs?.getString(_baselineKey());
    if (raw == null || raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw);
      return j is Map ? Map<String, dynamic>.from(j) : null;
    } catch (_) {
      return null;
    }
  }

  Future<int?> _enabledSsidCount() async {
    final cfg = ref.read(configClientProvider);
    if (cfg == null) return null;
    final r = await cfg.read('wireless');
    if (!r.ok) return null;
    final secs = <String, Map<String, dynamic>>{};
    for (final e in r.map.entries) {
      final v = e.value;
      if (v is Map<String, dynamic>) secs[e.key] = v;
    }
    final radios = parseWifiConfig(secs);
    var n = 0;
    for (final radio in radios) {
      for (final i in radio.ifaces) {
        if (!i.disabled && i.ssid.trim().isNotEmpty) n++;
      }
    }
    return n;
  }

  Future<void> _captureBaseline(FirmwareOtaStatus st) async {
    final prefs = _prefs();
    if (prefs == null) return;
    final ssidCount = await _enabledSsidCount();
    final baseline = {
      'fw': st.localBuildId,
      'ssid_count': ssidCount ?? 0,
      'at': DateTime.now().millisecondsSinceEpoch,
    };
    await prefs.setString(_baselineKey(), jsonEncode(baseline));
  }

  Future<void> _runRegression() async {
    if (_regBusy) return;
    final l10n = AppL10n.of(context);
    setState(() => _regBusy = true);
    final checks = <({String title, bool ok, String detail})>[];
    final baseline = _readBaseline();
    final baseFw = '${baseline?['fw'] ?? ''}';
    final baseSsid = (baseline?['ssid_count'] as num?)?.toInt() ?? 0;

    // 1) 固件版本（重新读取）
    var fw = _info;
    try {
      final c = ref.read(firmwareClientProvider);
      if (c != null) fw = await c.status();
    } catch (_) {}
    final currentFw = fw?.description ?? '';
    checks.add((
      title: l10n.fwRegressionCheckVersion,
      ok: currentFw.isNotEmpty,
      detail: baseFw.isNotEmpty
          ? l10n.fwRegressionVersionDetail(currentFw, baseFw)
          : l10n.fwRegressionVersionNoBaseline(currentFw),
    ));

    // 2) WAN / 蜂窝联网
    await ref.read(snapshotProvider.notifier).refreshNow();
    if (!mounted) return;
    final snap = ref.read(snapshotProvider).data;
    final up = snap?.uplinkKind != UplinkKind.offline && snap != null;
    String upDetail = l10n.fwRegressionUplinkOffline;
    if (up) {
      if (snap.uplinkKind == UplinkKind.cellular) {
        final m = snap.cellular?.modems.firstOrNull;
        upDetail = [
          l10n.fwRegressionUplinkOk,
          if (m != null && m.networkMode.isNotEmpty) m.networkMode,
          if (m != null && m.operator.isNotEmpty) m.operator,
        ].join(' · ');
      } else {
        upDetail = l10n.fwRegressionUplinkOk;
      }
    }
    checks.add((title: l10n.fwRegressionCheckUplink, ok: up, detail: upDetail));

    // 3) 无线 SSID 数量 + 4) 配置可读
    final ssidCount = await _enabledSsidCount();
    if (!mounted) return;
    final wifiOk =
        ssidCount != null && (baseSsid == 0 || ssidCount >= baseSsid);
    checks.add((
      title: l10n.fwRegressionCheckWifi,
      ok: wifiOk,
      detail: ssidCount == null
          ? l10n.fwRegressionConfigFailed
          : baseSsid > 0
          ? '${l10n.fwRegressionWifiDetail(ssidCount, baseSsid)}'
                '${ssidCount < baseSsid ? ' · ${l10n.fwRegressionWifiDropped}' : ''}'
          : l10n.fwRegressionWifiDetailNoBaseline(ssidCount),
    ));
    checks.add((
      title: l10n.fwRegressionCheckConfig,
      ok: ssidCount != null,
      detail: ssidCount != null
          ? l10n.fwRegressionConfigOk
          : l10n.fwRegressionConfigFailed,
    ));

    // 5) 设备身份（证书 pin 仍匹配配对记录；传输层已验证）
    final router = ref.read(activeRouterProvider);
    final idOk =
        router != null &&
        router.fingerprint.isNotEmpty &&
        snap != null &&
        snap.uplinkKind != UplinkKind.offline;
    checks.add((
      title: l10n.fwRegressionCheckIdentity,
      ok: idOk,
      detail: idOk
          ? l10n.fwRegressionIdentityOk
          : l10n.fwRegressionUplinkOffline,
    ));

    if (!mounted) return;
    setState(() {
      _regBusy = false;
      _regChecks = checks;
    });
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

  void _showLog(String log) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    showQzSheet<void>(
      context,
      builder: (ctx) => ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 560),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.fwOtaLogTitle,
                  textAlign: TextAlign.center,
                  style: QuartzType.heroTitle.copyWith(color: t.text),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: t.well,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: t.border),
                  ),
                  child: SelectableText(
                    log.isEmpty ? l10n.diagnosticsNoRaw : log,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      height: 1.45,
                      color: t.text,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                QzButton(
                  label: l10n.close,
                  kind: QzButtonKind.plain,
                  expand: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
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
                _otaCard(l10n, t, i),
                _regressionCard(l10n, t),
                const SizedBox(height: 8),
              ],
            ),
    );
  }

  Widget _regressionCard(AppL10n l10n, QuartzTokens t) {
    final issues = _regChecks.where((c) => !c.ok).length;
    return QuartzCard(
      title: l10n.fwRegressionTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.fwRegressionBody,
            style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
          ),
          const SizedBox(height: 10),
          if (_regChecks.isNotEmpty) ...[
            Row(
              children: [
                StatusDot(
                  issues == 0 ? DotKind.ok : DotKind.warn,
                  margin: const EdgeInsets.only(right: 8),
                ),
                Expanded(
                  child: Text(
                    issues == 0
                        ? l10n.fwRegressionPass
                        : l10n.fwRegressionIssues(issues),
                    style: QuartzType.bodyStrong.copyWith(color: t.text),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            for (final (i, c) in _regChecks.indexed)
              QzListRow(
                first: i == 0,
                showChevron: false,
                leading: StatusDot(
                  c.ok ? DotKind.ok : DotKind.warn,
                  margin: const EdgeInsets.only(right: 10),
                ),
                title: c.title,
                subtitle: c.detail,
              ),
            const SizedBox(height: 8),
          ],
          QzButton(
            label: _regBusy ? l10n.fwRegressionRunning : l10n.fwRegressionRun,
            kind: QzButtonKind.plain,
            expand: true,
            onPressed: _regBusy ? null : _runRegression,
          ),
        ],
      ),
    );
  }

  Widget _otaCard(AppL10n l10n, QuartzTokens t, FirmwareInfo i) {
    final ota = _ota;
    final cached = _cachedOta;
    final QzChip? chip = _otaBusy
        ? QzChip(l10n.fwUpdateChecking, kind: QzChipKind.muted)
        : ota == null
        ? null
        : ota.isAvailable
        ? QzChip(l10n.fwUpdateAvailable, kind: QzChipKind.warn)
        : ota.isCurrent
        ? QzChip(l10n.fwUpdateUpToDate, kind: QzChipKind.native)
        : QzChip(l10n.fwOtaCheckFailed, kind: QzChipKind.danger);

    Widget logButton(String log) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: QzButton(
        label: l10n.fwOtaShowLog,
        kind: QzButtonKind.ghost,
        size: QzButtonSize.small,
        expand: true,
        onPressed: () => _showLog(log),
      ),
    );

    Widget openButtons() => Row(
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
    );

    return QuartzCard(
      title: l10n.fwUpdateTitle,
      trailing: chip,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_otaBusy)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const QzSpinner(size: 16, stroke: 2),
                  const SizedBox(width: 10),
                  Text(
                    l10n.fwOtaChecking,
                    style: QuartzType.caption.copyWith(color: t.muted),
                  ),
                ],
              ),
            )
          else if (ota != null && ota.isError) ...[
            InfoBanner(
              title: l10n.fwOtaCheckFailed,
              body: ota.unsupported
                  ? l10n.fwOtaUnsupportedBody
                  : (_otaError ?? l10n.fwOtaCheckFailedBody),
              kind: DotKind.err,
            ),
            if (ota.unsupported)
              Text(
                l10n.fwOtaHint,
                style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
              )
            else
              Text(
                l10n.fwOtaCheckFailedBody,
                style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
              ),
            if (cached != null && !cached.isError) ...[
              const SizedBox(height: 8),
              Text(
                l10n.fwOtaCachedResult(_summary(l10n, cached)),
                style: QuartzType.caption.copyWith(color: t.faint, height: 1.5),
              ),
            ],
            if (ota.log.isNotEmpty) logButton(ota.log),
          ] else if (ota != null && ota.isAvailable) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    ota.latestBuildId.isEmpty
                        ? l10n.fwUpdateAvailable
                        : ota.latestBuildId,
                    style: QuartzType.bodyStrong.copyWith(
                      color: t.text,
                      fontSize: 18,
                    ),
                  ),
                ),
                if (ota.signatureOk)
                  QzChip(l10n.fwOtaSigned, kind: QzChipKind.native),
              ],
            ),
            const SizedBox(height: 8),
            KvRow(
              l10n.fwOtaCurrentVersion,
              ota.localBuildId.isEmpty ? '—' : ota.localBuildId,
              first: true,
            ),
            KvRow(
              l10n.fwOtaLatest,
              ota.latestBuildId.isEmpty ? '—' : ota.latestBuildId,
            ),
            if (ota.revision.isNotEmpty)
              KvRow(l10n.firmwareRevision, ota.revision),
            if (i.target.isNotEmpty) KvRow(l10n.fwOtaTarget, i.target),
            if (ota.device.isNotEmpty) KvRow(l10n.fwOtaDevice, ota.device),
            if (ota.imageName.isNotEmpty) _wide(l10n.fwOtaImage, ota.imageName),
            if (ota.imageSize > 0)
              KvRow(l10n.fwOtaSize, formatBytes(ota.imageSize)),
            KvRow(l10n.fwOtaSignature, l10n.fwOtaSignatureLine),
            if (ota.manifestUrl.isNotEmpty)
              _wide(l10n.fwOtaManifestUrl, ota.manifestUrl),
            const SizedBox(height: 8),
            Text(
              l10n.fwOtaAvailableBody,
              style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
            ),
            const SizedBox(height: 10),
            openButtons(),
            const SizedBox(height: 8),
            Text(
              l10n.fwUpdateGuide,
              style: QuartzType.caption.copyWith(color: t.muted),
            ),
            if (ota.log.isNotEmpty) logButton(ota.log),
          ] else if (ota != null && ota.isCurrent) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.fwOtaUpToDateBody,
                    style: QuartzType.body.copyWith(color: t.text),
                  ),
                ),
                if (ota.signatureOk) ...[
                  const SizedBox(width: 8),
                  QzChip(l10n.fwOtaSigned, kind: QzChipKind.native),
                ],
              ],
            ),
            const SizedBox(height: 8),
            KvRow(
              l10n.fwOtaCurrentVersion,
              ota.localBuildId.isEmpty ? '—' : ota.localBuildId,
              first: true,
            ),
            if (ota.latestBuildId.isNotEmpty)
              KvRow(l10n.fwOtaLatest, ota.latestBuildId),
            if (ota.revision.isNotEmpty)
              KvRow(l10n.firmwareRevision, ota.revision),
            if (i.target.isNotEmpty) KvRow(l10n.fwOtaTarget, i.target),
            if (ota.device.isNotEmpty) KvRow(l10n.fwOtaDevice, ota.device),
            KvRow(l10n.fwOtaSignature, l10n.fwOtaSignatureLine),
            if (ota.manifestUrl.isNotEmpty)
              _wide(l10n.fwOtaManifestUrl, ota.manifestUrl),
            const SizedBox(height: 10),
            openButtons(),
            if (ota.log.isNotEmpty) logButton(ota.log),
          ] else
            Text(
              l10n.fwOtaHint,
              style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
            ),
          const SizedBox(height: 10),
          QzButton(
            label: _otaBusy ? l10n.fwUpdateChecking : l10n.fwUpdateCheck,
            kind: QzButtonKind.plain,
            onPressed: _otaBusy ? null : _checkOta,
            expand: true,
          ),
        ],
      ),
    );
  }

  String _summary(AppL10n l10n, FirmwareOtaStatus s) {
    final state = s.isAvailable
        ? '${l10n.fwUpdateAvailable} ${s.latestBuildId}'
        : s.isCurrent
        ? l10n.fwUpdateUpToDate
        : l10n.fwOtaCheckFailed;
    final at = _cachedAt == null
        ? ''
        : ' · ${_fmtDate(_cachedAt!.toUtc().toIso8601String())}';
    return '$state$at';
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
