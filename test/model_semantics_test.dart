import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/cellular.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/features/service_names.dart';

void main() {
  group('Snapshot.uplinkKind', () {
    test('daemon net.wan.cellular wins even when ifname is eth2', () {
      final s = Snapshot.parse({
        'net': {
          'wan': {'up': true, 'ifname': 'eth2', 'cellular': true},
        },
        'cellular': {
          'available': true,
          'modems': [
            {'id': '8_1', 'network': 'eth2'},
          ],
        },
      })!;
      expect(s.wanCellular, isTrue);
      expect(s.uplinkKind, UplinkKind.cellular);
    });

    test('modem network matching ifname is cellular (old daemon)', () {
      final s = Snapshot.parse({
        'net': {
          'wan': {'up': true, 'ifname': 'eth2'},
        },
        'cellular': {
          'available': true,
          'modems': [
            {'id': '8_1', 'network': 'eth2'},
          ],
        },
      })!;
      expect(s.uplinkKind, UplinkKind.cellular);
    });

    test('wwan prefix remains cellular', () {
      final s = Snapshot.parse({
        'net': {
          'wan': {'up': true, 'ifname': 'wwan0'},
        },
      })!;
      expect(s.uplinkKind, UplinkKind.cellular);
    });

    test('ethernet WAN is not cellular', () {
      final s = Snapshot.parse({
        'net': {
          'wan': {'up': true, 'ifname': 'eth1'},
        },
        'cellular': {
          'available': true,
          'modems': [
            {'id': '8_1', 'network': 'eth2'},
          ],
        },
      })!;
      expect(s.wanCellular, isFalse);
      expect(s.uplinkKind, UplinkKind.ethernet);
    });

    test('down WAN is offline', () {
      final s = Snapshot.parse({
        'net': {
          'wan': {'up': false, 'ifname': 'eth1'},
        },
      })!;
      expect(s.uplinkKind, UplinkKind.offline);
    });
  });

  group('CellularModem', () {
    test('network field parsed for eth2 modem', () {
      final m = CellularModem.fromJson({'id': '8_1', 'network': 'eth2'});
      expect(m.network, 'eth2');
    });

    test('temperature 0 is treated as unreported', () {
      final m = CellularModem.fromJson({'id': '8_1', 'temp_c': 0});
      expect(m.tempC, isNull);
    });

    test('normal temperature kept', () {
      final m = CellularModem.fromJson({'id': '8_1', 'temp_c': 36.5});
      expect(m.tempC, 36.5);
    });
  });

  group('serviceDisplayName', () {
    test('brand names are stable across pages', () {
      expect(serviceDisplayName('qmodem'), 'QuartzModem');
      expect(serviceDisplayName('openclash'), 'OpenClash');
      expect(serviceDisplayName('bandix'), 'Bandix');
      expect(serviceDisplayName('tailscale'), 'Tailscale');
      expect(serviceDisplayName('quartz-daemon'), 'quartz-daemon');
    });

    test('unknown ids fall back to readable title case', () {
      expect(serviceDisplayName('my_service'), 'My service');
      expect(serviceDisplayName(''), '');
    });
  });
}
