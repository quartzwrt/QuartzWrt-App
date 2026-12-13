// 内嵌 Tailscale 远程设备扫描：纯候选筛选（不发起网络探测的路径）。
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/native/tailnet.dart';
import 'package:quartzwrt_app/remote/tailnet_scan.dart';

TailnetPeer _peer({required String host, required bool online}) => TailnetPeer(
  id: host,
  hostName: 'qt-${host.replaceAll('.', '-')}',
  dnsName: '',
  os: 'linux',
  userId: 1,
  online: online,
  active: false,
  exitNode: false,
  ips: [host],
);

PairedRouter _router(String host) => PairedRouter(
  id: 'dev',
  name: 'quartzwrt',
  model: 'NL68K',
  host: host,
  port: 443,
  fingerprint: 'ab' * 32,
  deviceId: 'dev',
  addedAt: 1,
  remoteHost: host,
  remoteOnly: true,
);

void main() {
  test('empty peer list yields empty result', () async {
    final out = await scanTailnetDevices(
      peers: const [],
      proxyAddr: '127.0.0.1:1',
      paired: const [],
    );
    expect(out, isEmpty);
  });

  test('offline peer is kept only when it matches a paired router', () async {
    final host = '100.64.0.2';
    final out = await scanTailnetDevices(
      peers: [_peer(host: host, online: false)],
      proxyAddr: '127.0.0.1:1',
      paired: [_router(host)],
    );
    expect(out, hasLength(1));
    expect(out.single.host, host);
    expect(out.single.paired, isNotNull);
    expect(out.single.online, isFalse);
  });

  test('offline unknown peer is omitted', () async {
    final out = await scanTailnetDevices(
      peers: [_peer(host: '100.64.0.9', online: false)],
      proxyAddr: '127.0.0.1:1',
      paired: const [],
    );
    expect(out, isEmpty);
  });
}
