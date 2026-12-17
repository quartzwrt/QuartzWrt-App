import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/features/router/wireless_model.dart';

void main() {
  group('parseWifiConfig', () {
    final sections = {
      'radio0': {
        'band': '5g',
        'channel': '36',
        'htmode': 'HE80',
        'txpower': '23',
      },
      'radio1': {'band': '2g', 'channel': '1', 'htmode': 'HE40'},
      'radio2': {'band': '5g', 'channel': '36', 'htmode': 'HE160'},
      'default_radio0': {
        'device': 'radio0',
        'ssid': 'Lab',
        'encryption': 'sae-mixed',
        'key': '__masked__',
      },
      'default_radio1': {
        'device': 'radio1',
        'ssid': 'Home-2.4G',
        'encryption': 'sae-mixed',
        'mode': 'ap',
      },
      'default_radio2': {
        'device': 'radio2',
        'ssid': 'Home',
        'encryption': 'sae-mixed',
        'mode': 'ap',
      },
    };

    test('groups ifaces by device and sorts 2.4G first', () {
      final radios = parseWifiConfig(sections);
      expect(radios.map((r) => r.id).toList(), ['radio1', 'radio0', 'radio2']);
      expect(radios.first.ifaces.single.ssid, 'Home-2.4G');
      expect(radios[1].txpower, 23);
      expect(radios[2].widthMHz, '160');
    });

    test('infers missing device binding from iface suffix', () {
      final radios = parseWifiConfig({
        'radio0': {'band': '5g'},
        'default_radio0': {'ssid': 'Legacy', 'encryption': 'psk2'},
      });
      expect(radios.single.ifaces.single.id, 'default_radio0');
    });

    test('finds same-band same-channel conflicts only when enabled', () {
      final radios = parseWifiConfig(sections);
      final c = findWifiConflicts(radios);
      expect(c, hasLength(1));
      expect(c.single.a, 'radio0');
      expect(c.single.b, 'radio2');
      expect(c.single.channel, '36');

      final disabled = parseWifiConfig({
        ...sections,
        'radio2': {
          'band': '5g',
          'channel': '36',
          'htmode': 'HE160',
          'disabled': '1',
        },
      });
      expect(findWifiConflicts(disabled), isEmpty);
    });
  });

  group('htmode / channel helpers', () {
    test('width and htmode mapping preserves PHY prefix', () {
      expect(widthOfHtmode('HE160'), '160');
      expect(htmodeForWidth('5g', 'HE160', '80'), 'HE80');
      expect(htmodeForWidth('2g', 'HE40', '20'), 'HE20');
      expect(htmodeForWidth('5g', 'VHT80', '40'), 'VHT40');
      expect(htmodeForWidth('5g', '', '80'), 'VHT80');
      expect(htmodeForWidth('2g', '', '40'), 'HT40');
    });

    test('width options differ by band', () {
      expect(wifiWidthOptions('2g'), ['20', '40']);
      expect(wifiWidthOptions('5g'), containsAll(['20', '40', '80', '160']));
    });

    test('channel options and DFS/recommended checks', () {
      expect(wifiChannelOptions('2g').first, 'auto');
      expect(wifiChannelOptions('2g'), contains('13'));
      expect(wifiChannelOptions('5g'), contains('165'));
      expect(isDfsChannel('5g', '52'), isTrue);
      expect(isDfsChannel('5g', '149'), isFalse);
      expect(isDfsChannel('2g', '52'), isFalse);
      expect(isRecommendedChannel('2g', '6'), isTrue);
      expect(isRecommendedChannel('5g', '40'), isFalse);
      expect(isRecommendedChannel('5g', 'auto'), isTrue);
    });
  });

  group('SSID / key validation', () {
    test('SSID accepts Chinese and enforces 32-byte limit', () {
      expect(validateWifiSsid('我的网络'), isNull);
      expect(validateWifiSsid(''), WifiSsidError.empty);
      expect(validateWifiSsid(' leading'), WifiSsidError.edgeSpace);
      expect(validateWifiSsid('a\tb'), WifiSsidError.control);
      // 11 个中文字符 = 33 字节 > 32
      expect(validateWifiSsid('一二三四五六七八九十甲'), WifiSsidError.tooLong);
    });

    test('key validation depends on encryption and untouched masked key', () {
      expect(validateWifiKey('none', '', untouched: false), isNull);
      expect(validateWifiKey('psk2', '', untouched: true), isNull);
      expect(
        validateWifiKey('psk2', '', untouched: false),
        WifiKeyError.required,
      );
      expect(
        validateWifiKey('psk2', '1234567', untouched: false),
        WifiKeyError.length,
      );
      expect(validateWifiKey('psk2', '12345678', untouched: false), isNull);
    });
  });
}
