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

/// 签名 OTA 清单检查结果（app-api `firmware.ota_check`，与设备升级器同源）。
class FirmwareOtaStatus {
  const FirmwareOtaStatus({
    required this.state,
    this.rc = 0,
    this.configured = false,
    this.signatureOk = false,
    this.localBuildId = '',
    this.latestBuildId = '',
    this.revision = '',
    this.manifestUrl = '',
    this.device = '',
    this.imageName = '',
    this.imageSize = 0,
    this.log = '',
    this.checkedAt = 0,
    this.timeout = false,
    this.unsupported = false,
  });

  /// current | available | error
  final String state;
  final int rc;
  final bool configured;
  final bool signatureOk;
  final String localBuildId;
  final String latestBuildId;
  final String revision;
  final String manifestUrl;
  final String device;
  final String imageName;
  final int imageSize;
  final String log;
  final int checkedAt;
  final bool timeout;
  final bool unsupported;

  bool get isCurrent => state == 'current';
  bool get isAvailable => state == 'available';
  bool get isError => state == 'error';

  factory FirmwareOtaStatus.fromJson(Map<String, dynamic> j) =>
      FirmwareOtaStatus(
        state: _otaState((j['state'] as String?) ?? 'error'),
        rc: (j['rc'] as num?)?.toInt() ?? 0,
        configured: j['configured'] == true,
        signatureOk: j['signature_ok'] == true,
        localBuildId: (j['local_build_id'] as String?) ?? '',
        latestBuildId: (j['latest_build_id'] as String?) ?? '',
        revision: (j['revision'] as String?) ?? '',
        manifestUrl: (j['manifest_url'] as String?) ?? '',
        device: (j['device'] as String?) ?? '',
        imageName: (j['image_name'] as String?) ?? '',
        imageSize: (j['image_size'] as num?)?.toInt() ?? 0,
        log: (j['log'] as String?) ?? '',
        checkedAt: (j['checked_at'] as num?)?.toInt() ?? 0,
        timeout: j['timeout'] == true,
        unsupported: j['unsupported'] == true,
      );

  Map<String, dynamic> toJson() => {
    'state': state,
    'rc': rc,
    'configured': configured,
    'signature_ok': signatureOk,
    'local_build_id': localBuildId,
    'latest_build_id': latestBuildId,
    'revision': revision,
    'manifest_url': manifestUrl,
    'device': device,
    'image_name': imageName,
    'image_size': imageSize,
    'log': log,
    'checked_at': checkedAt,
    'timeout': timeout,
    'unsupported': unsupported,
  };

  factory FirmwareOtaStatus.failure(
    String message, {
    bool unsupported = false,
  }) => FirmwareOtaStatus(
    state: 'error',
    log: message,
    unsupported: unsupported,
    checkedAt: DateTime.now().millisecondsSinceEpoch,
  );

  static String _otaState(String s) =>
      const ['current', 'available', 'error'].contains(s) ? s : 'error';
}

class FirmwareClient {
  const FirmwareClient(this._tm);
  final TokenManager _tm;

  Future<FirmwareInfo> status() async {
    final r = await _tm.call('firmware.status');
    if (!r.ok) throw Exception(r.error?.message ?? 'firmware status failed');
    return FirmwareInfo.fromJson(r.data);
  }

  /// 签名 OTA 清单检查（app-api r34+；旧固件 unsupported=true）。
  Future<FirmwareOtaStatus> otaCheck() async {
    final r = await _tm.call('firmware.ota_check');
    if (!r.ok) {
      final detail = r.error?.detail?.isNotEmpty == true
          ? r.error!.detail!
          : (r.error?.message ?? 'firmware OTA check failed');
      final code = r.error?.code ?? '';
      final lower = detail.toLowerCase();
      return FirmwareOtaStatus.failure(
        detail,
        unsupported:
            code == 'bad_request' ||
            code == 'unknown' ||
            lower.contains('unknown method') ||
            lower.contains('not found'),
      );
    }
    return FirmwareOtaStatus.fromJson(r.data);
  }
}

final firmwareClientProvider = Provider<FirmwareClient?>((ref) {
  final tm = ref.watch(tokenManagerProvider);
  return tm == null ? null : FirmwareClient(tm);
});
