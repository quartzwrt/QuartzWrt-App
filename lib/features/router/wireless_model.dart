// 无线配置视图模型与纯逻辑（设计草稿 §12：三层 IA / 选择器 / 校验 / 冲突检测）。
//
// 只消费 app-api `config.read('wireless')` 的白名单字段；不另立后端限制。
import 'dart:convert';

import 'config_common.dart';

class WifiIfaceView {
  const WifiIfaceView({required this.id, required this.data});

  final String id;
  final Map<String, dynamic> data;

  String get ssid => '${data['ssid'] ?? ''}';
  bool get disabled => configBool(data['disabled']);
  String get encryption => '${data['encryption'] ?? ''}';
  String get mode => '${data['mode'] ?? 'ap'}';
  String get network => configValueText(data['network']);
  String get device => '${data['device'] ?? ''}';
  bool get hidden => configBool(data['hidden']);
  bool get isolate => configBool(data['isolate']);
  bool get wmm {
    final raw = data['wmm'];
    // 未设置时 OpenWrt 默认 WMM=1；界面按 true 展示。
    return raw == null ? true : configBool(raw);
  }
}

class WifiRadioView {
  const WifiRadioView({
    required this.id,
    required this.device,
    required this.ifaces,
  });

  final String id;
  final Map<String, dynamic> device;
  final List<WifiIfaceView> ifaces;

  bool get disabled => configBool(device['disabled']);
  String get band => '${device['band'] ?? ''}';
  String get channel => '${device['channel'] ?? 'auto'}';
  String get htmode => '${device['htmode'] ?? ''}';
  int? get txpower => configInt(device['txpower']);
  String get country => '${device['country'] ?? ''}';
  String get density => '${device['cell_density'] ?? '0'}';
  int? get distance => configInt(device['distance']);
  String get widthMHz => widthOfHtmode(htmode);
}

class WifiConflict {
  const WifiConflict({
    required this.a,
    required this.b,
    required this.band,
    required this.channel,
  });

  final String a;
  final String b;
  final String band;
  final String channel;
}

/// wifi-iface 的识别特征（读面无类型字段；不含 band/channel 等射频键）。
bool isWifiIfaceConfig(Map<String, dynamic> v) =>
    v.containsKey('ssid') ||
    v.containsKey('encryption') ||
    v.containsKey('mode') ||
    v.containsKey('key');

int wifiBandRank(String band) => switch (band) {
  '2g' => 0,
  '5g' => 1,
  '6g' => 2,
  _ => 3,
};

/// 将 config.read('wireless') 的 section 映射按 radio/iface 分组。
List<WifiRadioView> parseWifiConfig(
  Map<String, Map<String, dynamic>> sections,
) {
  final devices = <MapEntry<String, Map<String, dynamic>>>[];
  final ifaces = <MapEntry<String, Map<String, dynamic>>>[];
  for (final e in sections.entries) {
    if (isWifiIfaceConfig(e.value)) {
      ifaces.add(e);
    } else {
      devices.add(e);
    }
  }
  // 兼容旧数据：iface 未写 device 时按同编号后缀推断（default_radio0 → radio0）。
  String inferRadio(String ifaceId) {
    final m = RegExp(r'(radio\d+)$').firstMatch(ifaceId);
    return m?.group(1) ?? '';
  }

  final out = <WifiRadioView>[];
  for (final d in devices) {
    final mine = <WifiIfaceView>[];
    for (final f in ifaces) {
      var dev = '${f.value['device'] ?? ''}';
      if (dev.isEmpty) dev = inferRadio(f.key);
      if (dev == d.key) mine.add(WifiIfaceView(id: f.key, data: f.value));
    }
    mine.sort((a, b) => a.id.compareTo(b.id));
    out.add(WifiRadioView(id: d.key, device: d.value, ifaces: mine));
  }
  out.sort((a, b) {
    final r = wifiBandRank(a.band).compareTo(wifiBandRank(b.band));
    return r != 0 ? r : a.id.compareTo(b.id);
  });
  return out;
}

String widthOfHtmode(String htmode) {
  final m = RegExp(r'(20|40|80|160|320)$').firstMatch(htmode);
  return m?.group(1) ?? '';
}

List<String> wifiWidthOptions(String band) => switch (band) {
  '2g' => const ['20', '40'],
  _ => const ['20', '40', '80', '160'],
};

/// 频宽选择 → htmode（保留现有 HT/VHT/HE/EHT 前缀，避免误换 PHY 模式）。
String htmodeForWidth(String band, String currentHtmode, String width) {
  var prefix = switch (band) {
    '2g' => 'HT',
    '5g' => 'VHT',
    _ => 'HE',
  };
  final m = RegExp(r'^(HT|VHT|HE|EHT)').firstMatch(currentHtmode);
  if (m != null) prefix = m.group(1)!;
  return '$prefix$width';
}

List<String> wifiChannelOptions(String band) {
  if (band == '2g') {
    return ['auto', for (var i = 1; i <= 13; i++) '$i'];
  }
  if (band == '6g') {
    return const [
      'auto',
      '1',
      '5',
      '9',
      '13',
      '17',
      '21',
      '25',
      '29',
      '33',
      '37',
      '41',
      '45',
      '49',
      '53',
      '57',
      '61',
      '65',
      '69',
      '73',
      '77',
      '81',
      '85',
      '89',
      '93',
    ];
  }
  return const [
    'auto',
    '36',
    '40',
    '44',
    '48',
    '52',
    '56',
    '60',
    '64',
    '100',
    '104',
    '108',
    '112',
    '116',
    '120',
    '124',
    '128',
    '132',
    '136',
    '140',
    '144',
    '149',
    '153',
    '157',
    '161',
    '165',
  ];
}

bool isDfsChannel(String band, String channel) {
  final n = int.tryParse(channel);
  return band == '5g' && n != null && n >= 52 && n <= 144;
}

bool isRecommendedChannel(String band, String channel) {
  if (channel == 'auto') return true;
  if (band == '2g') return const ['1', '6', '11'].contains(channel);
  if (band == '5g') return const ['36', '44', '149', '153'].contains(channel);
  return false;
}

/// 同频段、同信道、均启用的无线电冲突对（例如双 5G 都设为 36）。
List<WifiConflict> findWifiConflicts(List<WifiRadioView> radios) {
  final out = <WifiConflict>[];
  for (var i = 0; i < radios.length; i++) {
    final a = radios[i];
    if (a.disabled || a.band.isEmpty) continue;
    if (a.channel.isEmpty || a.channel == 'auto') continue;
    for (var j = i + 1; j < radios.length; j++) {
      final b = radios[j];
      if (b.disabled || b.band != a.band) continue;
      if (b.channel == a.channel) {
        out.add(
          WifiConflict(a: a.id, b: b.id, band: a.band, channel: a.channel),
        );
      }
    }
  }
  return out;
}

/// 支持在 App 内编辑的 AP 加密方式（企业 WPA / STA-Mesh 不在普通模式暴露）。
const wifiEncryptionOptions = [
  'sae-mixed',
  'psk2',
  'sae',
  'psk-mixed',
  'psk',
  'none',
];

/// 加密方式 → 下拉/审阅展示用的规范键（UI 层映射本地化文案）。
String wifiEncryptionKey(String raw) => switch (raw) {
  'none' => 'open',
  'psk2' => 'psk2',
  'sae' => 'sae',
  'sae-mixed' => 'saeMixed',
  'psk-mixed' => 'pskMixed',
  'psk' => 'psk',
  _ => '',
};

enum WifiSsidError { empty, tooLong, control, edgeSpace }

WifiSsidError? validateWifiSsid(String v) {
  if (v.isEmpty) return WifiSsidError.empty;
  if (v.trim() != v) return WifiSsidError.edgeSpace;
  for (final r in v.runes) {
    if (r < 0x20 || r == 0x7f) return WifiSsidError.control;
  }
  if (utf8.encode(v).length > 32) return WifiSsidError.tooLong;
  return null;
}

enum WifiKeyError { required, length }

WifiKeyError? validateWifiKey(
  String encryption,
  String key, {
  required bool untouched,
}) {
  if (encryption == 'none') return null;
  if (untouched) return null;
  if (key.isEmpty) return WifiKeyError.required;
  if (key.length < 8 || key.length > 63) return WifiKeyError.length;
  return null;
}

/// 已启用网络的名称摘要（列表副标题用）。
String wifiIfaceSummary(WifiRadioView r, String fallback) {
  final names = <String>[];
  for (final i in r.ifaces) {
    final s = i.ssid.trim();
    if (!i.disabled && s.isNotEmpty) names.add(s);
  }
  return names.isEmpty ? fallback : names.join(' / ');
}
