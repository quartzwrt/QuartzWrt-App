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

  test('wifi status model parse', () {
    final r = WifiStatusResult.fromJson({
      'available': true,
      'updated': 1760000000,
      'count': 1,
      'clients': 1,
      'interfaces': [
        {
          'name': 'phy1-ap0',
          'phy': 'phy1',
          'ssid': 'Home',
          'band': '5g',
          'channel': 36,
          'frequency': 5180,
          'htmode': 'HE160',
          'width_mhz': 160,
          'txpower': 30,
          'hardware': 'MediaTek MT7916AN',
          'clients': 1,
        },
      ],
    });
    expect(r.available, isTrue);
    expect(r.clients, 1);
    final i = r.interfaces.single;
    expect(i.ssid, 'Home');
    expect(i.channel, 36);
    expect(i.widthMhz, 160);
    expect(i.txpower, 30);
    expect(i.clients, 1);
    expect(WifiStatusResult.fromJson(const {}).available, isFalse);
  });
}
