// 服务展示名（App 内唯一来源）。
//
// 服务 id 来自 daemon 探针（`services.<id>`）；品牌名不随语言变化。
// 所有页面（概览服务卡、应用列表、应用详情、蜂窝入口）都从这里取，
// 禁止再按首字母大写或各页自建映射。
String serviceDisplayName(String id) {
  const names = {
    'qmodem': 'QuartzModem',
    'openclash': 'OpenClash',
    'bandix': 'Bandix',
    'dockerd': 'Docker',
    'tailscale': 'Tailscale',
    'quartz_daemon': 'quartz-daemon',
    'quartz-daemon': 'quartz-daemon',
    'homebox': 'HomeBox',
    'mosdns': 'MosDNS',
    'lucky': 'Lucky',
    'ttl': 'TTL',
    'easytier': 'EasyTier',
  };
  if (names.containsKey(id)) return names[id]!;
  if (id.isEmpty) return id;
  return id[0].toUpperCase() + id.substring(1).replaceAll('_', ' ');
}
