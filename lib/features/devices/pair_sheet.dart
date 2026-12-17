// 设备选择页的配对 sheet（局域网 / 远程共用）。
//
// 与首配页同一套 TOFU + 密码 + 证书 pin 语义；远程配对额外经 tsnet 本地
// CONNECT 代理出站，并把设备保存为 remoteOnly。
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/pairing.dart';
import '../../core/theme.dart';
import '../../discovery/mdns.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_text.dart';
import '../../state/app_state.dart';
import '../../widgets/quartz.dart';

/// 打开配对 sheet。成功时写入注册表/令牌并返回 true；调用方负责进入概览。
Future<bool> showPairSheet(
  BuildContext context,
  WidgetRef ref,
  DiscoveredRouter device, {
  String? proxyAddr,
  String? expectedFingerprint,
  bool fingerprintFromMdns = false,
  bool remoteOnly = false,
  bool remote = false,
}) async {
  final l10n = AppL10n.of(context);
  final passwordCtrl = TextEditingController();
  var busy = false;
  String? error;
  var showFp = false;

  final ok = await showQzSheet<bool>(
    context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        Future<void> doPair() async {
          final nav = Navigator.of(ctx);
          setSheet(() {
            busy = true;
            error = null;
          });
          try {
            final outcome = await pairRouter(
              host: device.host,
              port: device.port,
              password: passwordCtrl.text,
              deviceName: 'Quartz App',
              expectedFingerprint: expectedFingerprint,
              proxyAddr: proxyAddr,
            );
            final saved = remoteOnly
                ? outcome.router.copyWith(
                    remoteHost: device.host,
                    remotePort: device.port,
                    remoteOnly: true,
                  )
                : outcome.router;
            final registry = ref.read(registryProvider);
            await registry.upsert(saved);
            await registry.setActive(saved.id);
            await ref
                .read(tokenStoreProvider)
                .writeRefresh(saved.id, outcome.tokens.refreshToken);
            ref.invalidate(activeRouterProvider);
            nav.pop(true);
          } on PairException catch (e) {
            setSheet(() {
              busy = false;
              error = pairErrorText(l10n, e);
            });
          } catch (_) {
            setSheet(() {
              busy = false;
              error = l10n.errConnect;
            });
          }
        }

        final t = QuartzTokens.of(ctx);
        final fp = expectedFingerprint ?? device.fingerprint;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.pairTrustTitle,
              textAlign: TextAlign.center,
              style: QuartzType.heroTitle.copyWith(color: t.text),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.pairTrustBody,
              textAlign: TextAlign.center,
              style: QuartzType.caption.copyWith(color: t.muted, height: 1.5),
            ),
            if (remote) ...[
              const SizedBox(height: 6),
              Text(
                l10n.pairRemoteNote,
                textAlign: TextAlign.center,
                style: QuartzType.caption.copyWith(color: t.muted),
              ),
            ],
            const SizedBox(height: 12),
            KvRow(
              l10n.pairDeviceLabel,
              device.name,
              first: true,
              valueMono: false,
            ),
            KvRow(l10n.pairAddressLabel, '${device.host}:${device.port}'),
            KvRow(
              l10n.certFingerprint,
              fp.isEmpty ? l10n.pairFingerprintPending : _shortFp(fp),
            ),
            if (device.release.isNotEmpty)
              KvRow(l10n.firmwareLabel, device.release),
            if (fp.isNotEmpty) ...[
              const SizedBox(height: 4),
              QzButton(
                label: showFp
                    ? l10n.pairHideFingerprint
                    : l10n.pairShowFingerprint,
                kind: QzButtonKind.ghost,
                size: QzButtonSize.small,
                expand: true,
                onPressed: () => setSheet(() => showFp = !showFp),
              ),
              if (showFp)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: SelectableText(
                    fp,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      height: 1.45,
                      color: t.muted,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 12),
            QzField(
              controller: passwordCtrl,
              label: l10n.routerPassword,
              hint: l10n.routerPassword,
              obscure: true,
              autofocus: true,
              enabled: !busy,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.routerPasswordHint,
              textAlign: TextAlign.center,
              style: QuartzType.caption.copyWith(color: t.muted),
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: QuartzType.caption.copyWith(color: t.err),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: QzButton(
                    label: l10n.cancel,
                    kind: QzButtonKind.plain,
                    onPressed: busy ? null : () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: QzButton(
                    label: busy ? l10n.pairing : l10n.pairButton,
                    onPressed: busy ? null : doPair,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
  return ok == true;
}

String _shortFp(String fp) => fp.length >= 12
    ? '${fp.substring(0, 8)} … ${fp.substring(fp.length - 4)}'
    : fp;
