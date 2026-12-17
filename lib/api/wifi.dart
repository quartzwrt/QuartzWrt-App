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

/// 单个无线接口的运行态（app-api `wifi.status`；ubus iwinfo）。
class WifiIfaceStatus {
  const WifiIfaceStatus({
    this.name = '',
    this.phy = '',
    this.ssid = '',
    this.bssid = '',
    this.mode = '',
    this.band = '',
    this.channel = 0,
    this.frequency = 0,
    this.htmode = '',
    this.widthMhz = 0,
    this.txpower = 0,
    this.country = '',
    this.quality = 0,
    this.qualityMax = 0,
    this.signal = 0,
    this.noise = 0,
    this.bitrateKbps = 0,
    this.hwmode = '',
    this.hardware = '',
    this.encryption = false,
    this.clients = 0,
  });

  final String name;
  final String phy;
  final String ssid;
  final String bssid;
  final String mode;
  final String band;
  final int channel;
  final int frequency;
  final String htmode;
  final int widthMhz;
  final int txpower;
  final String country;
  final int quality;
  final int qualityMax;
  final int signal;
  final int noise;
  final int bitrateKbps;
  final String hwmode;
  final String hardware;
  final bool encryption;
  final int clients;

  factory WifiIfaceStatus.fromJson(Map<String, dynamic> j) => WifiIfaceStatus(
    name: (j['name'] as String?) ?? '',
    phy: (j['phy'] as String?) ?? '',
    ssid: (j['ssid'] as String?) ?? '',
    bssid: (j['bssid'] as String?) ?? '',
    mode: (j['mode'] as String?) ?? '',
    band: (j['band'] as String?) ?? '',
    channel: (j['channel'] as num?)?.toInt() ?? 0,
    frequency: (j['frequency'] as num?)?.toInt() ?? 0,
    htmode: (j['htmode'] as String?) ?? '',
    widthMhz: (j['width_mhz'] as num?)?.toInt() ?? 0,
    txpower: (j['txpower'] as num?)?.toInt() ?? 0,
    country: (j['country'] as String?) ?? '',
    quality: (j['quality'] as num?)?.toInt() ?? 0,
    qualityMax: (j['quality_max'] as num?)?.toInt() ?? 0,
    signal: (j['signal'] as num?)?.toInt() ?? 0,
    noise: (j['noise'] as num?)?.toInt() ?? 0,
    bitrateKbps: (j['bitrate_kbps'] as num?)?.toInt() ?? 0,
    hwmode: (j['hwmode'] as String?) ?? '',
    hardware: (j['hardware'] as String?) ?? '',
    encryption: j['encryption'] == true,
    clients: (j['clients'] as num?)?.toInt() ?? 0,
  );
}

class WifiStatusResult {
  const WifiStatusResult({
    this.available = false,
    this.updated = 0,
    this.count = 0,
    this.clients = 0,
    this.interfaces = const [],
  });

  final bool available;
  final int updated;
  final int count;
  final int clients;
  final List<WifiIfaceStatus> interfaces;

  factory WifiStatusResult.fromJson(Map<String, dynamic> j) => WifiStatusResult(
    available: j['available'] == true,
    updated: (j['updated'] as num?)?.toInt() ?? 0,
    count: (j['count'] as num?)?.toInt() ?? 0,
    clients: (j['clients'] as num?)?.toInt() ?? 0,
    interfaces: (j['interfaces'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(WifiIfaceStatus.fromJson)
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

  /// 运行态摘要（app-api r35+；旧固件返回 available=false / 抛异常由调用方容忍）。
  Future<WifiStatusResult> status() async {
    final r = await _tm.call('wifi.status');
    if (!r.ok) {
      throw Exception(r.error?.message ?? 'wifi status failed');
    }
    return WifiStatusResult.fromJson(r.data);
  }
}

final wifiClientProvider = Provider<WifiClient?>((ref) {
  final tm = ref.watch(tokenManagerProvider);
  return tm == null ? null : WifiClient(tm);
});
