// 路由器 tab 顶部：实时拓扑 + 主上行吞吐（P2 网络域）。
//
// 只用快照 `net`/`cellular`/`clients`，不新增 API；Wi-Fi radio 信息不在
// 快照里，因此拓扑只画 Internet → WAN → 路由器 → LAN，不编造信道/SSID。
import 'package:flutter/material.dart';

import '../../api/models.dart';
import '../../core/theme.dart';
import '../../format.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/quartz.dart';
import '../../widgets/sparkline.dart';
import '../cellular/cellular_display.dart';

class NetworkOverviewCard extends StatelessWidget {
  const NetworkOverviewCard({
    super.key,
    required this.snapshot,
    required this.routerName,
  });

  final Snapshot snapshot;
  final String routerName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final t = QuartzTokens.of(context);
    final wan = snapshot.wan;
    final up = wan['up'] == true;
    final ifname = (wan['ifname'] as String?)?.trim() ?? '';
    final proto = (wan['proto'] as String?)?.trim() ?? '';
    final ip4 = (wan['ipv4'] as String?) ?? '';
    final ip6 = (wan['ipv6'] as String?) ?? '';
    final modem = snapshot.cellular?.modems.firstOrNull;
    final mode = modem == null
        ? ''
        : (modem.networkMode.isNotEmpty
              ? modem.networkMode
              : modem.networkType);
    final operator = modem == null ? '' : cellularOperatorText(l10n, modem);
    final series = snapshot.series;
    final rxNow = formatBitRate((wan['rx_bps'] as num?) ?? 0);
    final txNow = formatBitRate((wan['tx_bps'] as num?) ?? 0);
    final peakRx = _peak(series?.$2);
    final peakTx = _peak(series?.$3);
    final online = snapshot.clientsOnline;
    final active = snapshot.clientsActive;
    final lanSub = active > 0
        ? l10n.clientsOnlineActive(online, active)
        : l10n.routerEntryClientsSub(online);

    Widget node({
      required String icon,
      required String title,
      required String subtitle,
      bool hot = false,
      bool bad = false,
    }) => Container(
      constraints: const BoxConstraints(minWidth: 150, maxWidth: 245),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: t.well.withValues(alpha: t.panelAlpha),
        borderRadius: BorderRadius.circular(QuartzRadii.sm + 2),
        border: Border.all(
          color: bad
              ? t.err.withValues(alpha: .55)
              : hot
              ? t.accent.withValues(alpha: .55)
              : t.border,
          width: hot || bad ? 1.2 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          QzIcon(
            icon,
            size: 16,
            color: bad
                ? t.err
                : hot
                ? t.accent
                : t.muted,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: QuartzType.bodyStrong.copyWith(
                    fontSize: 12.5,
                    color: t.text,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: t.muted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    Widget line() => Container(width: 1, height: 9, color: t.border);

    final internetSub = [
      if (ip4.isNotEmpty) 'IPv4',
      if (ip6.isNotEmpty) 'IPv6',
    ].join(' · ');
    final wanSub = up
        ? [
            snapshot.wanCellular ? ifname : mode,
            ip4.isEmpty ? '' : maskIp(ip4),
          ].where((x) => x.isNotEmpty).join(' · ')
        : l10n.networkTopoNoUplink;
    final uplinkText = [
      operator,
      mode,
      l10n.networkPrimaryUplink,
    ].where((x) => x.isNotEmpty).join(' · ');

    return QuartzCard(
      title: l10n.networkTopologyTitle,
      trailing: Text(
        [ifname, proto].where((x) => x.isNotEmpty).join(' · '),
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 10.5,
          color: t.faint,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: node(
              icon: QzIcons.globe,
              title: l10n.networkTopoInternet,
              subtitle: internetSub,
            ),
          ),
          Center(child: line()),
          Center(
            child: node(
              icon: QzIcons.navCellular,
              title: snapshot.wanCellular
                  ? [
                      l10n.networkPrimaryUplink,
                      mode,
                    ].where((x) => x.isNotEmpty).join(' · ')
                  : (ifname.isEmpty ? 'WAN' : 'WAN · $ifname'),
              subtitle: wanSub,
              hot: up,
              bad: !up,
            ),
          ),
          Center(child: line()),
          Center(
            child: node(
              icon: QzIcons.navRouter,
              title: routerName.isEmpty ? l10n.networkTopoRouter : routerName,
              subtitle: l10n.networkTopoOnline,
              hot: true,
            ),
          ),
          Center(child: line()),
          Center(
            child: node(
              icon: QzIcons.lan,
              title: l10n.networkTopoLan,
              subtitle: lanSub,
            ),
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: t.border),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _rate(context, l10n.bandixDownload, rxNow, accent: true),
              ),
              const SizedBox(width: 18),
              Expanded(child: _rate(context, l10n.bandixUpload, txNow)),
            ],
          ),
          const SizedBox(height: 2),
          Sparkline(data: series?.$2 ?? const [], color: t.accent, height: 38),
          if (uplinkText.isNotEmpty)
            Text(
              uplinkText,
              style: QuartzType.caption.copyWith(color: t.muted),
            ),
          const SizedBox(height: 2),
          Text(
            l10n.networkPeak(peakRx, peakTx),
            style: TextStyle(
              fontSize: 11,
              color: t.faint,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  static String _peak(List<num>? values) {
    if (values == null || values.isEmpty) return '—';
    final max = values.reduce((a, b) => a > b ? a : b);
    return formatBitRate(max);
  }

  static Widget _rate(
    BuildContext context,
    String label,
    String value, {
    bool accent = false,
  }) {
    final t = QuartzTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: t.faint)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 21,
              fontWeight: FontWeight.w600,
              color: accent ? t.accent : t.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
