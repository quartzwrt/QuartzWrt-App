// 路由器 · 无线（设计草稿 §12）：三层 IA 重写。
//
// 频段列表 → 频段详情（基本/高级/SSID 列表）→ SSID 编辑；
// 选择器代替原始 UCI 值；保存统一走「审阅旧→新 → apply(rollback,90s) → 确认条」。
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/config.dart';
import '../../api/wifi.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/quartz.dart';
import 'config_common.dart';
import 'wireless_model.dart';

String _bandLabel(AppL10n l10n, String band) => switch (band) {
  '2g' => l10n.wifiBand24,
  '5g' => l10n.wifiBand5,
  '6g' => l10n.wifiBand6,
  _ => band.isEmpty ? '—' : band,
};

String _genLabel(String htmode) {
  if (htmode.startsWith('EHT')) return 'Wi-Fi 7';
  if (htmode.startsWith('HE')) return 'Wi-Fi 6';
  if (htmode.startsWith('VHT')) return 'Wi-Fi 5';
  if (htmode.startsWith('HT')) return 'Wi-Fi 4';
  return '';
}

String _channelLabel(AppL10n l10n, String channel) =>
    channel.isEmpty || channel == 'auto' ? l10n.wifiChannelAuto : channel;

String _widthLabel(AppL10n l10n, String htmode) {
  final w = widthOfHtmode(htmode);
  return w.isEmpty ? l10n.configUnset : l10n.wifiWidthValue(w);
}

String _securityLabel(AppL10n l10n, String enc) => switch (enc) {
  'none' => l10n.wifiSecurityOpen,
  'psk2' => l10n.wifiSecurityPsk2,
  'sae' => l10n.wifiSecuritySae,
  'sae-mixed' => l10n.wifiSecuritySaeMixed,
  'psk-mixed' => l10n.wifiSecurityPskMixed,
  'psk' => l10n.wifiSecurityPsk,
  '' => l10n.configUnset,
  _ => enc,
};

String _densityLabel(AppL10n l10n, String v) => switch (v) {
  '0' || '' => l10n.wifiDensityDefault,
  '1' => l10n.wifiDensityLow,
  '2' => l10n.wifiDensityMedium,
  '3' => l10n.wifiDensityHigh,
  '4' => l10n.wifiDensityVeryHigh,
  _ => v,
};

String _countryLabel(AppL10n l10n, String code) => switch (code) {
  'CN' => l10n.wifiCountryCN,
  'US' => l10n.wifiCountryUS,
  'DE' => l10n.wifiCountryDE,
  'JP' => l10n.wifiCountryJP,
  'AU' => l10n.wifiCountryAU,
  'GB' => l10n.wifiCountryGB,
  '' => l10n.configUnset,
  _ => code,
};

String _wirelessErrText(AppL10n l10n, Object e) =>
    e is StateError ? e.message.toString() : l10n.configLoadFailedTitle;

List<WifiIfaceStatus> _matchLive(WifiRadioView r, WifiStatusResult? live) {
  if (live == null || !live.available) return const [];
  final ssids = r.ifaces
      .map((i) => i.ssid.trim())
      .where((s) => s.isNotEmpty)
      .toSet();
  if (ssids.isEmpty) return const [];
  return [
    for (final st in live.interfaces)
      if (ssids.contains(st.ssid.trim())) st,
  ];
}

Future<Map<String, Map<String, dynamic>>> _readWireless(ConfigClient c) async {
  final r = await c.read('wireless');
  if (!r.ok) {
    throw StateError(apiErrorText(r.error));
  }
  final out = <String, Map<String, dynamic>>{};
  for (final e in r.map.entries) {
    final v = e.value;
    if (v is Map<String, dynamic>) out[e.key] = v;
  }
  return out;
}

class WirelessPage extends ConsumerStatefulWidget {
  const WirelessPage({super.key});

  @override
  ConsumerState<WirelessPage> createState() => _WirelessPageState();
}

class _WirelessPageState extends ConsumerState<WirelessPage> {
  bool _loading = true;
  String _error = '';
  List<WifiRadioView> _radios = const [];
  WifiStatusResult? _live;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final client = ref.read(configClientProvider);
    if (client == null) return;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final sections = await _readWireless(client);
      WifiStatusResult? live;
      final wifi = ref.read(wifiClientProvider);
      if (wifi != null) {
        try {
          live = await wifi.status();
        } catch (_) {
          live = null;
        }
      }
      if (!mounted) return;
      setState(() {
        _radios = parseWifiConfig(sections);
        _live = live;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _wirelessErrText(AppL10n.of(context), e);
        _loading = false;
      });
    }
  }

  Future<void> _openRadio(WifiRadioView r) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => WirelessRadioPage(radioId: r.id)),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final conflicts = findWifiConflicts(_radios);
    final ssidCount = _radios.fold<int>(0, (n, r) => n + r.ifaces.length);
    return Scaffold(
      appBar: QzAppBar(
        titleText: l10n.routerEntryWireless,
        actions: [
          QzIconButton(
            icon: QzIcons.refresh,
            tooltip: l10n.refresh,
            onTap: _loading ? null : _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: QzSpinner(size: 22))
          : QzRefresh(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (_error.isNotEmpty) ...[
                    InfoBanner(title: l10n.configLoadFailedTitle, body: _error),
                    QzButton(
                      label: l10n.retry,
                      kind: QzButtonKind.plain,
                      expand: true,
                      onPressed: _load,
                    ),
                    const SizedBox(height: 10),
                  ],
                  QuartzCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.wifiSummaryCount(_radios.length, ssidCount),
                          style: QuartzType.bodyStrong.copyWith(
                            color: t.text,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.wifiSummaryHint,
                          style: QuartzType.caption.copyWith(
                            color: t.muted,
                            height: 1.5,
                          ),
                        ),
                        if (_live?.available == true) ...[
                          const SizedBox(height: 4),
                          Text(
                            l10n.wifiLiveSummary(_live!.count, _live!.clients),
                            style: QuartzType.caption.copyWith(
                              color: t.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ] else if (_live != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            l10n.wifiLiveUnavailable,
                            style: QuartzType.caption.copyWith(color: t.faint),
                          ),
                        ],
                      ],
                    ),
                  ),
                  for (final c in conflicts)
                    InfoBanner(
                      title: l10n.wifiConflictTitle,
                      body: l10n.wifiConflictBody(
                        '${_bandLabel(l10n, c.band)} · ch ${c.channel}（${c.a} ↔ ${c.b}）',
                      ),
                    ),
                  QzListGroup(
                    children: [
                      QzListRow(
                        first: true,
                        icon: QzIcons.search,
                        title: l10n.wifiScanEntry,
                        subtitle: l10n.wifiScanHint,
                        onTap: () => context.push('/router/wireless/scan'),
                      ),
                    ],
                  ),
                  QzSectionLabel(l10n.wifiRadiosSection),
                  if (_radios.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          l10n.wirelessEmpty,
                          textAlign: TextAlign.center,
                          style: QuartzType.caption.copyWith(color: t.faint),
                        ),
                      ),
                    ),
                  for (final r in _radios) _radioCard(l10n, t, r),
                  const SizedBox(height: 8),
                ],
              ),
            ),
    );
  }

  Widget _radioCard(AppL10n l10n, QuartzTokens t, WifiRadioView r) {
    final gen = _genLabel(r.htmode);
    final title = gen.isEmpty
        ? _bandLabel(l10n, r.band)
        : '${_bandLabel(l10n, r.band)} · $gen';
    final summary = wifiIfaceSummary(r, l10n.wifiNoIfaces);
    final lives = _matchLive(r, _live);
    final live = lives.isEmpty ? null : lives.first;
    final liveClients = lives.fold<int>(0, (n, s) => n + s.clients);
    final statusLine = live != null
        ? 'ch ${live.channel}${live.widthMhz > 0 ? ' · ${live.widthMhz} MHz' : ''} · ${l10n.wifiClients(liveClients)} · ${r.id}'
        : 'ch ${_channelLabel(l10n, r.channel)} · ${_widthLabel(l10n, r.htmode)} · ${r.id}';
    return QzPanel(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: QzPressable(
        onTap: () => _openRadio(r),
        highlight: true,
        borderRadius: BorderRadius.circular(QuartzRadii.md),
        semanticLabel: title,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: t.well,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: t.border),
                ),
                child: Center(
                  child: QzIcon(
                    QzIcons.wifi,
                    size: 19,
                    color: r.disabled ? t.faint : t.accent,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: QuartzType.bodyStrong.copyWith(
                              color: r.disabled ? t.muted : t.text,
                            ),
                          ),
                        ),
                        if (r.disabled) ...[
                          const SizedBox(width: 6),
                          QzChip(l10n.wifiDisabledTag, kind: QzChipKind.muted),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: QuartzType.caption.copyWith(
                        color: r.disabled ? t.faint : t.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: QuartzType.caption.copyWith(
                        color: t.faint,
                        fontSize: 11.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              QzIcon(QzIcons.chevronRight, size: 16, color: t.faint),
            ],
          ),
        ),
      ),
    );
  }
}

class WirelessRadioPage extends ConsumerStatefulWidget {
  const WirelessRadioPage({super.key, required this.radioId});

  final String radioId;

  @override
  ConsumerState<WirelessRadioPage> createState() => _WirelessRadioPageState();
}

class _WirelessRadioPageState extends ConsumerState<WirelessRadioPage> {
  bool _loading = true;
  String _error = '';
  List<WifiRadioView> _radios = const [];
  WifiRadioView? _radio;
  WifiStatusResult? _live;

  bool _enabled = true;
  String _channel = 'auto';
  String _htmode = '';
  int? _txpower;
  String _country = '';
  String _density = '0';
  final _distanceCtl = TextEditingController();
  bool _advOpen = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _distanceCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final client = ref.read(configClientProvider);
    if (client == null) return;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final sections = await _readWireless(client);
      final radios = parseWifiConfig(sections);
      WifiRadioView? radio;
      for (final r in radios) {
        if (r.id == widget.radioId) radio = r;
      }
      WifiStatusResult? live;
      final wifi = ref.read(wifiClientProvider);
      if (wifi != null) {
        try {
          live = await wifi.status();
        } catch (_) {
          live = null;
        }
      }
      if (!mounted) return;
      if (radio == null) {
        setState(() {
          _loading = false;
          _radios = radios;
          _error = AppL10n.of(context).wirelessEmpty;
        });
        return;
      }
      _enabled = !radio.disabled;
      _channel = radio.channel.isEmpty ? 'auto' : radio.channel;
      _htmode = radio.htmode;
      _txpower = radio.txpower;
      _country = radio.country;
      _density = radio.density.isEmpty ? '0' : radio.density;
      _distanceCtl.text = radio.distance == null ? '' : '${radio.distance}';
      setState(() {
        _radios = radios;
        _radio = radio;
        _live = live;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _wirelessErrText(AppL10n.of(context), e);
        _loading = false;
      });
    }
  }

  List<ConfigEdit> _edits() {
    final r = _radio;
    if (r == null) return const [];
    final l10n = AppL10n.of(context);
    final out = <ConfigEdit>[];
    if (_enabled == r.disabled) {
      out.add(
        ConfigEdit(
          'wireless',
          r.id,
          'disabled',
          !_enabled,
          label: l10n.wifiRadioEnabled,
          oldValue: r.disabled,
        ),
      );
    }
    if (_channel != r.channel) {
      out.add(
        ConfigEdit(
          'wireless',
          r.id,
          'channel',
          _channel,
          label: l10n.wirelessChannel,
          oldValue: r.channel,
        ),
      );
    }
    if (_htmode != r.htmode && _htmode.isNotEmpty) {
      out.add(
        ConfigEdit(
          'wireless',
          r.id,
          'htmode',
          _htmode,
          label: l10n.wifiWidthTitle,
          oldValue: r.htmode,
        ),
      );
    }
    if (_txpower != r.txpower && _txpower != null) {
      out.add(
        ConfigEdit(
          'wireless',
          r.id,
          'txpower',
          _txpower,
          label: l10n.wifiTxPower,
          oldValue: r.txpower,
        ),
      );
    }
    if (_country != r.country && _country.isNotEmpty) {
      out.add(
        ConfigEdit(
          'wireless',
          r.id,
          'country',
          _country,
          label: l10n.wifiCountry,
          oldValue: r.country,
        ),
      );
    }
    if (_density != r.density) {
      out.add(
        ConfigEdit(
          'wireless',
          r.id,
          'cell_density',
          _density,
          label: l10n.wifiCellDensity,
          oldValue: r.density,
        ),
      );
    }
    final distText = _distanceCtl.text.trim();
    final dist = distText.isEmpty ? null : int.tryParse(distText);
    if (dist != r.distance && dist != null) {
      out.add(
        ConfigEdit(
          'wireless',
          r.id,
          'distance',
          dist,
          label: l10n.wifiDistance,
          oldValue: r.distance,
        ),
      );
    }
    return out;
  }

  List<String> _conflictPartners() {
    final r = _radio;
    if (r == null) return const [];
    final out = <String>[];
    for (final x in _radios) {
      if (x.id == r.id || x.disabled || x.band != r.band) continue;
      if (x.channel.isNotEmpty &&
          x.channel != 'auto' &&
          x.channel == _channel) {
        out.add(x.id);
      }
    }
    return out;
  }

  Future<void> _save() async {
    final l10n = AppL10n.of(context);
    final distText = _distanceCtl.text.trim();
    if (distText.isNotEmpty) {
      final n = int.tryParse(distText);
      if (n == null || n < 0 || n > 100000) {
        showConfigSnack(context, l10n.wifiDistanceInvalid);
        return;
      }
    }
    final edits = _edits();
    if (edits.isEmpty) {
      showConfigSnack(context, l10n.configNoChanges);
      return;
    }
    setState(() => _saving = true);
    final r = _radio!;
    final disabling = r.disabled == false && !_enabled;
    final outcome = await applyConfigEdits(
      context,
      ref,
      edits: edits,
      danger: disabling,
      dangerBody: disabling ? l10n.wifiDisableWarning : null,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (outcome != null) await _load();
  }

  Future<String?> _pick({
    required String title,
    required List<(String, String, String?)> options,
    required String current,
  }) {
    final t = QuartzTokens.of(context);
    return showQzSheet<String>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: QuartzType.heroTitle.copyWith(color: t.text),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final (i, o) in options.indexed)
                    QzListRow(
                      first: i == 0,
                      title: o.$2,
                      subtitle: o.$3,
                      showChevron: false,
                      trailing: o.$1 == current
                          ? QzIcon(QzIcons.check, size: 18, color: t.accent)
                          : null,
                      onTap: () => Navigator.of(ctx).pop(o.$1),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          QzButton(
            label: AppL10n.of(ctx).cancel,
            kind: QzButtonKind.plain,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  Future<void> _pickChannel() async {
    final l10n = AppL10n.of(context);
    final r = _radio!;
    final partners = <String, String>{
      for (final x in _radios)
        if (x.id != r.id && !x.disabled && x.band == r.band) x.channel: x.id,
    };
    final opts = <(String, String, String?)>[];
    for (final ch in wifiChannelOptions(r.band)) {
      final label = ch == 'auto' ? l10n.wifiChannelAuto : ch;
      final notes = <String>[];
      if (isRecommendedChannel(r.band, ch)) notes.add(l10n.wifiRecommended);
      if (isDfsChannel(r.band, ch)) notes.add(l10n.wifiDfsNote);
      final other = partners[ch];
      if (ch != 'auto' && other != null) {
        notes.add(l10n.wifiConflictWith(other));
      }
      opts.add((ch, label, notes.isEmpty ? null : notes.join(' · ')));
    }
    final picked = await _pick(
      title: l10n.wirelessChannel,
      options: opts,
      current: _channel,
    );
    if (picked != null) setState(() => _channel = picked);
  }

  Future<void> _pickWidth() async {
    final l10n = AppL10n.of(context);
    final r = _radio!;
    final opts = [
      for (final w in wifiWidthOptions(r.band))
        (w, l10n.wifiWidthValue(w), w == '20' ? l10n.wifiRecommended : null),
    ];
    final picked = await _pick(
      title: l10n.wifiWidthTitle,
      options: opts,
      current: widthOfHtmode(_htmode),
    );
    if (picked != null) {
      setState(() => _htmode = htmodeForWidth(r.band, _htmode, picked));
    }
  }

  Future<void> _pickTxPower() async {
    final l10n = AppL10n.of(context);
    final cur = _txpower;
    final vals = <int>{10, 17, 23, 30, ?cur}.toList()..sort();
    final opts = [
      for (final v in vals)
        ('$v', l10n.wifiTxPowerDbm(v), v == 23 ? l10n.wifiRecommended : null),
    ];
    final picked = await _pick(
      title: l10n.wifiTxPower,
      options: opts,
      current: cur == null ? '' : '$cur',
    );
    if (picked != null) setState(() => _txpower = int.tryParse(picked));
  }

  Future<void> _pickCountry() async {
    final l10n = AppL10n.of(context);
    final codes = ['CN', 'US', 'DE', 'JP', 'AU', 'GB'];
    if (_country.isNotEmpty && !codes.contains(_country)) codes.add(_country);
    final opts = [for (final c in codes) (c, _countryLabel(l10n, c), null)];
    final picked = await _pick(
      title: l10n.wifiCountry,
      options: opts,
      current: _country,
    );
    if (picked != null) setState(() => _country = picked);
  }

  Future<void> _pickDensity() async {
    final l10n = AppL10n.of(context);
    final opts = [
      for (final v in const ['0', '1', '2', '3', '4'])
        (v, _densityLabel(l10n, v), v == '0' ? l10n.wifiRecommended : null),
    ];
    final picked = await _pick(
      title: l10n.wifiCellDensity,
      options: opts,
      current: _density,
    );
    if (picked != null) setState(() => _density = picked);
  }

  Future<void> _openSsid(WifiIfaceView i) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            WirelessSsidPage(radioId: widget.radioId, ifaceId: i.id),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final r = _radio;
    final edits = r == null ? const <ConfigEdit>[] : _edits();
    final conflicts = _conflictPartners();
    final liveList = r == null
        ? const <WifiIfaceStatus>[]
        : _matchLive(r, _live);
    final live = liveList.isEmpty ? null : liveList.first;
    final liveClients = liveList.fold<int>(0, (n, s) => n + s.clients);
    String? liveIfaceText(WifiIfaceView iface) {
      for (final st in liveList) {
        if (st.ssid.trim() == iface.ssid.trim()) {
          return l10n.wifiClients(st.clients);
        }
      }
      return null;
    }

    return Scaffold(
      appBar: QzAppBar(
        title: r == null
            ? Text(l10n.routerEntryWireless)
            : Text('${_bandLabel(l10n, r.band)} · ${r.id}'),
        actions: [
          QzIconButton(
            icon: QzIcons.refresh,
            tooltip: l10n.refresh,
            onTap: _loading || _saving ? null : _load,
          ),
        ],
      ),
      bottomNavigationBar: r == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: QzButton(
                  label: _saving
                      ? l10n.configSaving
                      : (edits.isEmpty
                            ? l10n.save
                            : l10n.wifiSaveCount(edits.length)),
                  expand: true,
                  onPressed: _saving || edits.isEmpty ? null : _save,
                ),
              ),
            ),
      body: _loading
          ? const Center(child: QzSpinner(size: 22))
          : _error.isNotEmpty && r == null
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: InfoBanner(
                title: l10n.configLoadFailedTitle,
                body: _error,
              ),
            )
          : QzRefresh(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  for (final c in conflicts)
                    InfoBanner(
                      title: l10n.wifiConflictTitle,
                      body: l10n.wifiConflictWith(c),
                    ),
                  if (_live != null)
                    QuartzCard(
                      title: l10n.wifiLiveSection,
                      child: live == null
                          ? Text(
                              _live!.available
                                  ? l10n.wifiLiveNotFound
                                  : l10n.wifiLiveUnavailable,
                              style: QuartzType.caption.copyWith(
                                color: t.muted,
                                height: 1.5,
                              ),
                            )
                          : Column(
                              children: [
                                KvRow(
                                  l10n.wifiLiveChannelWidth,
                                  'ch ${live.channel}${live.widthMhz > 0 ? ' · ${live.widthMhz} MHz' : ''}',
                                  first: true,
                                ),
                                if (live.txpower > 0)
                                  KvRow(
                                    l10n.wifiLiveTxPower,
                                    '${live.txpower} dBm',
                                  ),
                                if (live.hardware.isNotEmpty)
                                  KvRow(l10n.wifiLiveHardware, live.hardware),
                                KvRow(l10n.wifiLiveClients, '$liveClients'),
                              ],
                            ),
                    ),
                  QuartzCard(
                    title: l10n.wifiBasicSection,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.wifiRadioEnabled,
                                style: QuartzType.body.copyWith(color: t.text),
                              ),
                            ),
                            QzToggle(
                              value: _enabled,
                              semanticLabel: l10n.wifiRadioEnabled,
                              onChanged: _saving
                                  ? null
                                  : (v) => setState(() => _enabled = v),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        QzSelectRow(
                          label: l10n.wirelessChannel,
                          value: _channelLabel(l10n, _channel),
                          enabled: !_saving,
                          onTap: _pickChannel,
                        ),
                        QzSelectRow(
                          label: l10n.wifiWidthTitle,
                          value: _widthLabel(l10n, _htmode),
                          enabled: !_saving,
                          onTap: _pickWidth,
                        ),
                        if (isDfsChannel(r!.band, _channel)) ...[
                          const SizedBox(height: 6),
                          Text(
                            l10n.wifiDfsNote,
                            style: QuartzType.caption.copyWith(
                              color: t.warn,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  QuartzCard(
                    title: l10n.wifiSsidSection,
                    padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
                    child: r.ifaces.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.only(right: 8, bottom: 8),
                            child: Text(
                              l10n.wifiNoIfaces,
                              style: QuartzType.caption.copyWith(
                                color: t.muted,
                              ),
                            ),
                          )
                        : Column(
                            children: [
                              for (final (i, iface) in r.ifaces.indexed)
                                QzListRow(
                                  first: i == 0,
                                  compact: true,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 0,
                                    vertical: 8,
                                  ),
                                  title: iface.ssid.isEmpty
                                      ? l10n.wifiSsidNotSet
                                      : iface.ssid,
                                  subtitle: [
                                    _securityLabel(l10n, iface.encryption),
                                    if (iface.disabled) l10n.wifiDisabledTag,
                                    if (iface.network.isNotEmpty) iface.network,
                                    if (!iface.disabled) ?liveIfaceText(iface),
                                  ].join(' · '),
                                  onTap: _saving
                                      ? null
                                      : () => _openSsid(iface),
                                ),
                            ],
                          ),
                  ),
                  QzPanel(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: QzPressable(
                      onTap: () => setState(() => _advOpen = !_advOpen),
                      highlight: true,
                      borderRadius: BorderRadius.circular(QuartzRadii.md - 1),
                      semanticLabel: l10n.wifiAdvancedOptions,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.wifiAdvancedOptions,
                                    style: QuartzType.bodyStrong.copyWith(
                                      color: t.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.wifiAdvancedHint,
                                    style: QuartzType.caption.copyWith(
                                      color: t.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            QzIcon(
                              _advOpen
                                  ? QzIcons.chevronDown
                                  : QzIcons.chevronRight,
                              size: 16,
                              color: t.faint,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_advOpen)
                    QuartzCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          QzSelectRow(
                            label: l10n.wifiTxPower,
                            value: _txpower == null
                                ? l10n.wifiTxPowerAuto
                                : l10n.wifiTxPowerDbm(_txpower!),
                            enabled: !_saving,
                            onTap: _pickTxPower,
                          ),
                          QzSelectRow(
                            label: l10n.wifiCountry,
                            value: _countryLabel(l10n, _country),
                            enabled: !_saving,
                            onTap: _pickCountry,
                          ),
                          QzSelectRow(
                            label: l10n.wifiCellDensity,
                            value: _densityLabel(l10n, _density),
                            enabled: !_saving,
                            onTap: _pickDensity,
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: QzField(
                              controller: _distanceCtl,
                              label: l10n.wifiDistance,
                              hint: l10n.wifiDistanceHint,
                              enabled: !_saving,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(height: 8),
                          KvRow(
                            l10n.wirelessHtmode,
                            _htmode.isEmpty ? l10n.configUnset : _htmode,
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
    );
  }
}

class WirelessSsidPage extends ConsumerStatefulWidget {
  const WirelessSsidPage({
    super.key,
    required this.radioId,
    required this.ifaceId,
  });

  final String radioId;
  final String ifaceId;

  @override
  ConsumerState<WirelessSsidPage> createState() => _WirelessSsidPageState();
}

class _WirelessSsidPageState extends ConsumerState<WirelessSsidPage> {
  bool _loading = true;
  String _error = '';
  WifiIfaceView? _iface;
  String _band = '';

  final _ssidCtl = TextEditingController();
  final _keyCtl = TextEditingController();
  bool _enabled = true;
  String _enc = 'psk2';
  bool _hidden = false;
  bool _isolate = false;
  bool _wmm = true;
  bool _advOpen = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ssidCtl.dispose();
    _keyCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final client = ref.read(configClientProvider);
    if (client == null) return;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final sections = await _readWireless(client);
      final radios = parseWifiConfig(sections);
      WifiIfaceView? found;
      var band = '';
      for (final r in radios) {
        for (final i in r.ifaces) {
          if (i.id == widget.ifaceId) {
            found = i;
            band = r.band;
          }
        }
      }
      if (!mounted) return;
      if (found == null) {
        setState(() {
          _loading = false;
          _error = AppL10n.of(context).wifiNoIfaces;
        });
        return;
      }
      _ssidCtl.text = found.ssid;
      _keyCtl.clear();
      _enabled = !found.disabled;
      _enc = found.encryption.isEmpty ? 'psk2' : found.encryption;
      _hidden = found.hidden;
      _isolate = found.isolate;
      _wmm = found.wmm;
      setState(() {
        _iface = found;
        _band = band;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _wirelessErrText(AppL10n.of(context), e);
        _loading = false;
      });
    }
  }

  String get _keyHint {
    final raw = '${_iface?.data['key'] ?? ''}';
    final l10n = AppL10n.of(context);
    return raw.isNotEmpty ? l10n.configSensitiveHint : l10n.wifiKeyNewHint;
  }

  List<ConfigEdit> _edits() {
    final i = _iface;
    if (i == null) return const [];
    final l10n = AppL10n.of(context);
    final out = <ConfigEdit>[];
    final ssid = _ssidCtl.text;
    if (ssid != i.ssid) {
      out.add(
        ConfigEdit(
          'wireless',
          i.id,
          'ssid',
          ssid,
          label: l10n.wirelessSsid,
          oldValue: i.ssid,
        ),
      );
    }
    if (_enc != i.encryption) {
      out.add(
        ConfigEdit(
          'wireless',
          i.id,
          'encryption',
          _enc,
          label: l10n.wifiSecurity,
          oldValue: i.encryption,
        ),
      );
    }
    final key = _keyCtl.text;
    if (_enc != 'none' && key.isNotEmpty) {
      out.add(
        ConfigEdit(
          'wireless',
          i.id,
          'key',
          key,
          label: l10n.wirelessKey,
          sensitive: true,
        ),
      );
    }
    if (_enabled == i.disabled) {
      out.add(
        ConfigEdit(
          'wireless',
          i.id,
          'disabled',
          !_enabled,
          label: l10n.wifiSsidEnabled,
          oldValue: i.disabled,
        ),
      );
    }
    if (_hidden != i.hidden) {
      out.add(
        ConfigEdit(
          'wireless',
          i.id,
          'hidden',
          _hidden,
          label: l10n.wirelessHidden,
          oldValue: i.hidden,
        ),
      );
    }
    if (_isolate != i.isolate) {
      out.add(
        ConfigEdit(
          'wireless',
          i.id,
          'isolate',
          _isolate,
          label: l10n.wirelessIsolate,
          oldValue: i.isolate,
        ),
      );
    }
    if (_wmm != i.wmm) {
      out.add(
        ConfigEdit(
          'wireless',
          i.id,
          'wmm',
          _wmm,
          label: l10n.wirelessWmm,
          oldValue: i.wmm,
        ),
      );
    }
    return out;
  }

  Future<void> _save() async {
    final l10n = AppL10n.of(context);
    final i = _iface;
    if (i == null) return;
    final ssid = _ssidCtl.text;
    final ssidErr = validateWifiSsid(ssid);
    if (ssidErr != null) {
      showConfigSnack(context, switch (ssidErr) {
        WifiSsidError.empty => l10n.wifiSsidEmptyError,
        WifiSsidError.tooLong => l10n.wifiSsidTooLongError,
        WifiSsidError.control => l10n.wifiSsidControlError,
        WifiSsidError.edgeSpace => l10n.wifiSsidEdgeError,
      });
      return;
    }
    final existingKey = '${i.data['key'] ?? ''}';
    final key = _keyCtl.text;
    final keyErr = validateWifiKey(
      _enc,
      key,
      untouched: key.isEmpty && existingKey.isNotEmpty,
    );
    if (keyErr != null) {
      showConfigSnack(context, switch (keyErr) {
        WifiKeyError.required => l10n.wifiKeyRequiredError,
        WifiKeyError.length => l10n.wifiKeyLengthError,
      });
      return;
    }
    final edits = _edits();
    if (edits.isEmpty) {
      showConfigSnack(context, l10n.configNoChanges);
      return;
    }
    final openNetwork = _enc == 'none' && i.encryption != 'none';
    final disabling = i.disabled == false && !_enabled;
    setState(() => _saving = true);
    final outcome = await applyConfigEdits(
      context,
      ref,
      edits: edits,
      danger: openNetwork || disabling,
      dangerBody: openNetwork
          ? l10n.wifiOpenWarning
          : (disabling ? l10n.wifiIfaceDisabledWarning : null),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (outcome != null) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final i = _iface;
    final edits = i == null ? const <ConfigEdit>[] : _edits();
    final encOptions = <String>[
      ...wifiEncryptionOptions,
      if (i != null &&
          i.encryption.isNotEmpty &&
          !wifiEncryptionOptions.contains(i.encryption))
        i.encryption,
    ];
    return Scaffold(
      appBar: QzAppBar(
        title: Text(
          _band.isEmpty
              ? l10n.wifiSsidEditTitle
              : '${_bandLabel(l10n, _band)} · ${l10n.wifiSsidEditTitle}',
        ),
      ),
      bottomNavigationBar: i == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: QzButton(
                  label: _saving
                      ? l10n.configSaving
                      : (edits.isEmpty
                            ? l10n.save
                            : l10n.wifiSaveCount(edits.length)),
                  expand: true,
                  onPressed: _saving || edits.isEmpty ? null : _save,
                ),
              ),
            ),
      body: _loading
          ? const Center(child: QzSpinner(size: 22))
          : _error.isNotEmpty && i == null
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: InfoBanner(
                title: l10n.configLoadFailedTitle,
                body: _error,
              ),
            )
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                QuartzCard(
                  title: l10n.wifiSsidSection,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      QzField(
                        controller: _ssidCtl,
                        label: l10n.wirelessSsid,
                        hint: l10n.wifiSsidNameHint,
                        enabled: !_saving,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 10),
                      QzSelectRow(
                        label: l10n.wifiSecurity,
                        value: _securityLabel(l10n, _enc),
                        enabled: !_saving,
                        onTap: () async {
                          final picked = await showQzSheet<String>(
                            context,
                            builder: (ctx) => Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  l10n.wifiSecurity,
                                  textAlign: TextAlign.center,
                                  style: QuartzType.heroTitle.copyWith(
                                    color: t.text,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                for (final (idx, e) in encOptions.indexed)
                                  QzListRow(
                                    first: idx == 0,
                                    title: _securityLabel(l10n, e),
                                    subtitle: e == 'none'
                                        ? l10n.wifiOpenShort
                                        : null,
                                    showChevron: false,
                                    trailing: e == _enc
                                        ? QzIcon(
                                            QzIcons.check,
                                            size: 18,
                                            color: t.accent,
                                          )
                                        : null,
                                    onTap: () => Navigator.of(ctx).pop(e),
                                  ),
                                const SizedBox(height: 8),
                                QzButton(
                                  label: l10n.cancel,
                                  kind: QzButtonKind.plain,
                                  onPressed: () => Navigator.of(ctx).pop(),
                                ),
                              ],
                            ),
                          );
                          if (picked != null) setState(() => _enc = picked);
                        },
                      ),
                      if (_enc == 'none') ...[
                        const SizedBox(height: 4),
                        Text(
                          l10n.wifiOpenWarning,
                          style: QuartzType.caption.copyWith(
                            color: t.warn,
                            height: 1.5,
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 10),
                        QzField(
                          controller: _keyCtl,
                          label: l10n.wirelessKey,
                          hint: _keyHint,
                          obscure: true,
                          enabled: !_saving,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.wifiSsidEnabled,
                              style: QuartzType.body.copyWith(color: t.text),
                            ),
                          ),
                          QzToggle(
                            value: _enabled,
                            semanticLabel: l10n.wifiSsidEnabled,
                            onChanged: _saving
                                ? null
                                : (v) => setState(() => _enabled = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                QzPanel(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: QzPressable(
                    onTap: () => setState(() => _advOpen = !_advOpen),
                    highlight: true,
                    borderRadius: BorderRadius.circular(QuartzRadii.md - 1),
                    semanticLabel: l10n.wifiAdvancedOptions,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.wifiAdvancedOptions,
                              style: QuartzType.bodyStrong.copyWith(
                                color: t.text,
                              ),
                            ),
                          ),
                          QzIcon(
                            _advOpen
                                ? QzIcons.chevronDown
                                : QzIcons.chevronRight,
                            size: 16,
                            color: t.faint,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_advOpen)
                  QuartzCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _toggleRow(
                          t,
                          l10n.wirelessHidden,
                          _hidden,
                          (v) => setState(() => _hidden = v),
                        ),
                        _toggleRow(
                          t,
                          l10n.wirelessIsolate,
                          _isolate,
                          (v) => setState(() => _isolate = v),
                        ),
                        _toggleRow(
                          t,
                          l10n.wirelessWmm,
                          _wmm,
                          (v) => setState(() => _wmm = v),
                        ),
                        const SizedBox(height: 6),
                        KvRow(l10n.wirelessMode, l10n.wifiModeAp),
                        KvRow(
                          l10n.wirelessNetwork,
                          (i?.network.isNotEmpty ?? false)
                              ? i!.network
                              : l10n.configUnset,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.wifiModeReadonlyHint,
                          style: QuartzType.caption.copyWith(
                            color: t.muted,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
    );
  }

  Widget _toggleRow(
    QuartzTokens t,
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: QuartzType.body.copyWith(color: t.text)),
          ),
          QzToggle(
            value: value,
            semanticLabel: label,
            onChanged: _saving ? null : onChanged,
          ),
        ],
      ),
    );
  }
}
