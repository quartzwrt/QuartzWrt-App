import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/wifi.dart';

void main() {
  test('wifi scan model parse', () {
    final r = WifiScanResult.fromJson({
      'device': 'phy0-ap0',
      'cells': [
        {
          'ssid': 'test',
          'bssid': 'aa:bb:cc:dd:ee:ff',
          'band': 2,
          'channel': 11,
          'mhz': 2462,
          'signal': -60,
          'width_mhz': 40,
          'security': {
            'enabled': true,
            'authentication': ['psk', 'sae'],
          },
        },
      ],
    });
    expect(r.device, 'phy0-ap0');
    final c = r.cells.single;
    expect(c.ssid, 'test');
    expect(c.mhz, 2462);
    expect(c.widthMhz, 40);
    expect(c.securityEnabled, isTrue);
    expect(c.auth, ['psk', 'sae']);
  });
}
