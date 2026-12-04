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
}
