// M4 无线信道扫描（app-api wifi.scan）。
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/token_manager.dart';
import '../state/app_state.dart';

class WifiCell {
  const WifiCell({
    this.ssid = '',
    this.bssid = '',
    this.band = 0,
    this.channel = 0,
    this.mhz = 0,
    this.signal = 0,
    this.widthMhz = 0,
    this.securityEnabled = false,
    this.auth = const [],
  });

  final String ssid;
  final String bssid;
  final int band;
  final int channel;
  final int mhz;
  final int signal;
  final int widthMhz;
  final bool securityEnabled;
  final List<String> auth;

  factory WifiCell.fromJson(Map<String, dynamic> j) {
    final sec = j['security'];
    final s = sec is Map<String, dynamic> ? sec : const <String, dynamic>{};
    return WifiCell(
      ssid: (j['ssid'] as String?) ?? '',
      bssid: (j['bssid'] as String?) ?? '',
      band: (j['band'] as num?)?.toInt() ?? 0,
      channel: (j['channel'] as num?)?.toInt() ?? 0,
      mhz: (j['mhz'] as num?)?.toInt() ?? 0,
      signal: (j['signal'] as num?)?.toInt() ?? 0,
      widthMhz: (j['width_mhz'] as num?)?.toInt() ?? 0,
      securityEnabled: s['enabled'] == true,
      auth: (s['authentication'] as List? ?? const [])
          .whereType<String>()
          .toList(growable: false),
    );
  }
}

class WifiScanResult {
  const WifiScanResult({this.device = '', this.cells = const []});
  final String device;
  final List<WifiCell> cells;

  factory WifiScanResult.fromJson(Map<String, dynamic> j) => WifiScanResult(
    device: (j['device'] as String?) ?? '',
    cells: (j['cells'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(WifiCell.fromJson)
        .toList(growable: false),
  );
}

class WifiClient {
  const WifiClient(this._tm);
  final TokenManager _tm;

  Future<WifiScanResult> scan({String? device}) async {
    final r = await _tm.call('wifi.scan', {
      if (device != null && device.isNotEmpty) 'device': device,
    });
    if (!r.ok) {
      throw Exception(r.error?.message ?? 'scan failed');
    }
    return WifiScanResult.fromJson(r.data);
  }
}

final wifiClientProvider = Provider<WifiClient?>((ref) {
  final tm = ref.watch(tokenManagerProvider);
  return tm == null ? null : WifiClient(tm);
});
