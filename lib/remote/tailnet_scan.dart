// 内嵌 Tailscale 远程设备扫描（设备选择页远程 tab）。
//
// peer 列表由 native/tailnet 的 NetInfoJSON 提供；本层对在线 peer 调用
// 未认证的 app-api `info`（经 tsnet 本地 CONNECT 代理），只保留确实运行
// QuartzWrt 的设备，并把证书指纹与本地已配对记录对齐。
//
// 扫描本身是 TOFU（captureMode）：只读取信息，不保存信任；真正配对仍走
// pairRouter 的密码 + 指纹校验流程。
import '../api/client.dart';
import '../api/models.dart';
import '../native/tailnet.dart';

class TailnetDevice {
  const TailnetDevice({
    required this.peer,
    this.info,
    this.fingerprint = '',
    this.paired,
    this.needRepair = false,
    this.error = '',
  });

  final TailnetPeer peer;
  final RouterInfo? info;
  final String fingerprint;
  final PairedRouter? paired;

  /// 已配对记录的指纹与本次握手不一致（重刷固件/换了证书）。
  final bool needRepair;

  /// 扫描失败原因（仅对已配对但本轮不可达的设备保留）。
  final String error;

  String get host {
    if (peer.primaryIp.isNotEmpty) return peer.primaryIp;
    return peer.dnsName;
  }

  String get name {
    final n = info?.name ?? '';
    if (n.isNotEmpty) return n;
    if (peer.hostName.isNotEmpty) return peer.hostName;
    return host;
  }

  String get model => info?.model ?? paired?.model ?? '';
  String get release => info?.release ?? '';
  bool get online => peer.online && error.isEmpty;
}

/// 扫描 tailnet peer，返回可管理的 QuartzWrt 设备。
///
/// - 在线 peer：`info` 成功才纳入；失败则只在它已是本地已配对设备时保留
///   （显示为不可达，便于用户知道设备还在 tailnet 里）。
/// - 离线 peer：不探测，只保留能按地址对上本地已配对记录的设备。
Future<List<TailnetDevice>> scanTailnetDevices({
  required List<TailnetPeer> peers,
  required String proxyAddr,
  required List<PairedRouter> paired,
  Duration timeout = const Duration(seconds: 4),
}) async {
  final results = await Future.wait(
    peers.map((peer) => _scanPeer(peer, proxyAddr, paired, timeout)),
  );
  final out = results.whereType<TailnetDevice>().toList();
  out.sort((a, b) {
    if ((a.paired != null) != (b.paired != null)) {
      return a.paired != null ? -1 : 1;
    }
    if (a.online != b.online) return a.online ? -1 : 1;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
  return out;
}

Future<TailnetDevice?> _scanPeer(
  TailnetPeer peer,
  String proxyAddr,
  List<PairedRouter> paired,
  Duration timeout,
) async {
  final host = peer.primaryIp.isNotEmpty ? peer.primaryIp : peer.dnsName;
  if (host.isEmpty) return null;

  final known = _matchByAddress(paired, peer, host);
  if (!peer.online) {
    return known == null ? null : TailnetDevice(peer: peer, paired: known);
  }

  final pin = PinPolicy(captureMode: true);
  try {
    final client = QuartzApiClient.withPolicy(
      'https://$host:443',
      pin,
      proxyAddr: proxyAddr,
    );
    final r = await client.info().timeout(timeout);
    if (!r.ok) {
      return known == null
          ? null
          : TailnetDevice(
              peer: peer,
              paired: known,
              error: r.error?.code ?? '',
            );
    }
    final info = RouterInfo.fromPayload(r.data);
    if (info.name.isEmpty &&
        info.model.isEmpty &&
        info.release.isEmpty &&
        known == null) {
      return null;
    }
    final fp = pin.capturedHex ?? '';
    final byFp = fp.isEmpty ? null : _matchByFingerprint(paired, fp);
    final matched = byFp ?? known;
    final needRepair =
        matched != null &&
        matched.fingerprint.isNotEmpty &&
        fp.isNotEmpty &&
        matched.fingerprint != fp;
    return TailnetDevice(
      peer: peer,
      info: info,
      fingerprint: fp,
      paired: matched,
      needRepair: needRepair,
    );
  } on Object catch (e) {
    if (known == null) return null;
    return TailnetDevice(
      peer: peer,
      paired: known,
      error: e.runtimeType.toString(),
    );
  }
}

PairedRouter? _matchByAddress(
  List<PairedRouter> paired,
  TailnetPeer peer,
  String host,
) {
  for (final r in paired) {
    if (r.remoteHost == host ||
        r.host == host ||
        (peer.dnsName.isNotEmpty &&
            (r.remoteHost == peer.dnsName || r.host == peer.dnsName))) {
      return r;
    }
  }
  return null;
}

PairedRouter? _matchByFingerprint(List<PairedRouter> paired, String fp) {
  for (final r in paired) {
    if (r.fingerprint.isNotEmpty && r.fingerprint == fp) return r;
  }
  return null;
}
