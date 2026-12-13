// 路由器端 Tailscale 控制面（luci-app-tailscale-quartz v2.0.0 / WP-20）。
//
// App 经 quartz-app-api 的 action 转发调用 quartz.tailscale：
// status / self_check / login / logout / apply / config_get / config_set。
// 登录/apply 使用长超时（转发层 25s/30s），避免默认 10s 接收超时截断。
import '../auth/token_manager.dart';

class TailscaleException implements Exception {
  const TailscaleException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'TailscaleException($code: $message)';
}

class TailscalePeer {
  const TailscalePeer({
    required this.hostname,
    required this.os,
    required this.online,
    required this.ip,
    required this.dnsName,
    required this.relay,
    required this.curAddr,
  });

  final String hostname;
  final String os;
  final bool online;
  final String ip;
  final String dnsName;
  final String relay;
  final String curAddr;

  factory TailscalePeer.fromJson(Map<String, dynamic> j) => TailscalePeer(
    hostname: (j['hostname'] as String?) ?? '',
    os: (j['os'] as String?) ?? '',
    online: j['online'] == true,
    ip: (j['ip'] as String?) ?? '',
    dnsName: (j['dns_name'] as String?) ?? '',
    relay: (j['relay'] as String?) ?? '',
    curAddr: (j['cur_addr'] as String?) ?? '',
  );
}

class TailscaleStatus {
  const TailscaleStatus({
    required this.installed,
    required this.running,
    required this.enabled,
    required this.backendState,
    required this.ip4,
    required this.ip6,
    required this.dnsName,
    required this.hostname,
    required this.tailnetName,
    required this.version,
    required this.peersOnline,
    required this.peers,
    required this.exitNodes,
    required this.subnetRoutes,
    required this.authUrl,
    required this.health,
  });

  final bool installed;
  final bool running;
  final bool enabled;
  final String backendState;
  final String ip4;
  final String ip6;
  final String dnsName;
  final String hostname;
  final String tailnetName;
  final String version;
  final int peersOnline;
  final List<TailscalePeer> peers;
  final List<String> exitNodes;
  final List<String> subnetRoutes;
  final String authUrl;
  final List<String> health;

  bool get needsLogin => backendState == 'NeedsLogin';
  bool get online => running && backendState == 'Running';

  factory TailscaleStatus.fromJson(Map<String, dynamic> j) => TailscaleStatus(
    installed: j['installed'] == true,
    running: j['running'] == true,
    enabled: j['enabled'] == true,
    backendState: (j['backend_state'] as String?) ?? '',
    ip4: (j['ip4'] as String?) ?? '',
    ip6: (j['ip6'] as String?) ?? '',
    dnsName: (j['dns_name'] as String?) ?? '',
    hostname: (j['hostname'] as String?) ?? '',
    tailnetName: (j['tailnet_name'] as String?) ?? '',
    version: (j['version'] as String?) ?? '',
    peersOnline: (j['peers_online'] as num?)?.toInt() ?? 0,
    peers: ((j['peers'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TailscalePeer.fromJson)
        .toList(),
    exitNodes: ((j['exit_nodes'] as List?) ?? const [])
        .whereType<String>()
        .toList(),
    subnetRoutes: ((j['subnet_routes'] as List?) ?? const [])
        .whereType<String>()
        .toList(),
    authUrl: (j['auth_url'] as String?) ?? '',
    health: ((j['health'] as List?) ?? const []).whereType<String>().toList(),
  );
}

class TailscaleCheckItem {
  const TailscaleCheckItem({
    required this.id,
    required this.ok,
    required this.level,
    required this.detail,
  });

  final String id;
  final bool ok;
  final String level;
  final String detail;

  factory TailscaleCheckItem.fromJson(Map<String, dynamic> j) =>
      TailscaleCheckItem(
        id: (j['id'] as String?) ?? '',
        ok: j['ok'] == true,
        level: (j['level'] as String?) ?? 'info',
        detail: (j['detail'] as String?) ?? '',
      );
}

class TailscaleLogin {
  const TailscaleLogin({
    required this.url,
    required this.state,
    required this.already,
  });

  final String url;
  final String state;
  final bool already;

  factory TailscaleLogin.fromJson(Map<String, dynamic> j) => TailscaleLogin(
    url: (j['url'] as String?) ?? '',
    state: (j['state'] as String?) ?? '',
    already: j['already'] == true,
  );
}

/// 页面可注入的接口（widget 测试用假实现）。
abstract interface class TailscaleControl {
  Future<TailscaleStatus> status();
  Future<List<TailscaleCheckItem>> selfCheck();
  Future<TailscaleLogin> login();
  Future<void> logout();
  Future<void> apply();
  Future<void> configSet(Map<String, dynamic> data);
}

/// app-api action 包装：`{action, result:{data: <上游载荷>}}`。
/// 旧/直连形态可能是裸载荷；两种都接受。
Map<String, dynamic> unwrapTailscalePayload(Map<String, dynamic> payload) {
  final result = payload['result'];
  if (result is Map<String, dynamic>) {
    final data = result['data'];
    if (data is Map<String, dynamic>) return data;
  }
  return payload;
}

class TailscaleApi implements TailscaleControl {
  TailscaleApi(this._tm);

  final TokenManager _tm;

  Future<Map<String, dynamic>> _action(
    String id, {
    Map<String, dynamic> args = const {},
    Duration? timeout,
  }) async {
    final params = {'action': id, 'args': args};
    final r = timeout == null
        ? await _tm.call('action', params)
        : await _tm.callWithTimeout('action', params, timeout);
    if (!r.ok) {
      throw TailscaleException(
        r.error?.code ?? 'transport',
        r.error?.message ?? '',
      );
    }
    final payload = unwrapTailscalePayload(r.data);
    final err = payload['error'];
    if (err is String && err.isNotEmpty) {
      throw TailscaleException('tailscale', err);
    }
    return payload;
  }

  @override
  Future<TailscaleStatus> status() async =>
      TailscaleStatus.fromJson(await _action('tailscale.status'));

  @override
  Future<List<TailscaleCheckItem>> selfCheck() async {
    final p = await _action('tailscale.self_check');
    return ((p['items'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TailscaleCheckItem.fromJson)
        .toList();
  }

  @override
  Future<TailscaleLogin> login() async => TailscaleLogin.fromJson(
    await _action('tailscale.login', timeout: const Duration(seconds: 30)),
  );

  @override
  Future<void> logout() async {
    final p = await _action('tailscale.logout');
    if (p['success'] != true) {
      throw TailscaleException('tailscale', '${p['error'] ?? 'logout failed'}');
    }
  }

  @override
  Future<void> apply() async {
    final p = await _action(
      'tailscale.apply',
      timeout: const Duration(seconds: 35),
    );
    if (p['success'] != true) {
      throw TailscaleException(
        'tailscale',
        '${p['output'] ?? p['error'] ?? 'apply failed'}',
      );
    }
  }

  @override
  Future<void> configSet(Map<String, dynamic> data) async {
    final p = await _action('tailscale.config_set', args: data);
    if (p['success'] != true) {
      throw TailscaleException(
        'tailscale',
        '${p['error'] ?? 'config_set failed'}',
      );
    }
  }
}
