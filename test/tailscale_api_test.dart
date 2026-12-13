// tailscale.* app-api 包装解包 + 状态模型。
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/tailscale.dart';

void main() {
  test('unwraps app-api action result.data', () {
    final p = unwrapTailscalePayload({
      'action': 'tailscale.status',
      'result': {
        'data': {'enabled': true, 'ip4': '100.1.2.3'},
      },
    });
    expect(p['enabled'], isTrue);
    expect(p['ip4'], '100.1.2.3');
  });

  test('accepts a bare payload', () {
    final p = unwrapTailscalePayload({'enabled': true});
    expect(p['enabled'], isTrue);
  });

  test('parses status fields', () {
    final s = TailscaleStatus.fromJson({
      'installed': true,
      'running': true,
      'enabled': true,
      'backend_state': 'Running',
      'ip4': '100.64.0.5',
      'dns_name': 'quartzwrt.tail.ts.net',
      'hostname': 'quartzwrt',
      'tailnet_name': 'demo',
      'version': '1.104.1',
      'peers_online': 3,
      'peers': [
        {
          'hostname': 'phone',
          'os': 'android',
          'online': true,
          'ip': '100.1.1.2',
        },
      ],
      'auth_url': '',
      'health': [],
    });
    expect(s.online, isTrue);
    expect(s.peersOnline, 3);
    expect(s.peers.single.hostname, 'phone');
  });
}
