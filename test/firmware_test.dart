import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/firmware.dart';

void main() {
  test('firmware info parse', () {
    final i = FirmwareInfo.fromJson({
      'description': 'QuartzWrt test (ImmortalWrt 25.12)',
      'distribution': 'ImmortalWrt',
      'release': '25.12-SNAPSHOT',
      'revision': 'r0+38284',
      'target': 'rockchip/armv8',
      'ota_url': 'https://sources.quartzwrt.org/quartz-feed',
    });
    expect(i.description, contains('QuartzWrt'));
    expect(i.target, 'rockchip/armv8');
    expect(i.otaUrl, startsWith('https://'));
  });
  _otaTests();
}

void _otaTests() {
  test('firmware OTA status parse + failure', () {
    final s = FirmwareOtaStatus.fromJson({
      'state': 'available',
      'rc': 10,
      'configured': true,
      'signature_ok': true,
      'local_build_id': 'v0.2.7',
      'latest_build_id': 'v0.2.8',
      'revision': 'r0+38300-abc',
      'image_name': 'img.gz',
      'image_size': 69318276,
    });
    expect(s.isAvailable, isTrue);
    expect(s.signatureOk, isTrue);
    expect(s.latestBuildId, 'v0.2.8');
    expect(s.imageSize, 69318276);
    expect(FirmwareOtaStatus.fromJson({'state': 'weird'}).isError, isTrue);
    final f = FirmwareOtaStatus.failure('bad', unsupported: true);
    expect(f.isError, isTrue);
    expect(f.unsupported, isTrue);
    final round = FirmwareOtaStatus.fromJson(s.toJson());
    expect(round.state, 'available');
    expect(round.signatureOk, isTrue);
  });
}
