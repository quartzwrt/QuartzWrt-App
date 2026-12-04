// M5b 只读固件状态（app-api firmware.status）。
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/token_manager.dart';
import '../state/app_state.dart';

class FirmwareInfo {
  const FirmwareInfo({
    this.description = '',
    this.distribution = '',
    this.release = '',
    this.revision = '',
    this.target = '',
    this.otaUrl = '',
  });

  final String description;
  final String distribution;
  final String release;
  final String revision;
  final String target;
  final String otaUrl;

  factory FirmwareInfo.fromJson(Map<String, dynamic> j) => FirmwareInfo(
    description: (j['description'] as String?) ?? '',
    distribution: (j['distribution'] as String?) ?? '',
    release: (j['release'] as String?) ?? '',
    revision: (j['revision'] as String?) ?? '',
    target: (j['target'] as String?) ?? '',
    otaUrl: (j['ota_url'] as String?) ?? '',
  );
}

class FirmwareClient {
  const FirmwareClient(this._tm);
  final TokenManager _tm;

  Future<FirmwareInfo> status() async {
    final r = await _tm.call('firmware.status');
    if (!r.ok) throw Exception(r.error?.message ?? 'firmware status failed');
    return FirmwareInfo.fromJson(r.data);
  }
}

final firmwareClientProvider = Provider<FirmwareClient?>((ref) {
  final tm = ref.watch(tokenManagerProvider);
  return tm == null ? null : FirmwareClient(tm);
});
