// 软件包风险分层（设计草稿 §13.2 P0/P1）：App 侧先行的保守分类。
//
// - system：基础系统组件（与固件配套，默认不进入批量升级，引导固件升级）
// - driver：内核模块与驱动固件（单独确认，可能重启无线/网络）
// - app：应用与工具（安全更新默认批）
enum PackageKind { app, driver, system }

const _systemExact = {
  'base-files',
  'busybox',
  'ubox',
  'logd',
  'procd',
  'ubus',
  'uci',
  'netifd',
  'dropbear',
  'dnsmasq',
  'dnsmasq-full',
  'hostapd',
  'hostapd-common',
  'wpad',
  'wpad-basic',
  'wpad-basic-mbedtls',
  'wpad-mbedtls',
  'firewall',
  'firewall4',
  'iptables',
  'nftables',
  'openssl',
  'libopenssl',
  'libc',
  'libgcc',
  'libpthread',
  'librt',
  'libubox',
  'libubus',
  'libuci',
  'libnl',
  'libjson-c',
  'libwolfssl',
  'mbedtls',
  'fstools',
  'mtd',
  'uboot',
  'swconfig',
  'apk',
  'opkg',
  'ca-bundle',
  'ca-certificates',
  'luci-base',
};

const _systemPrefixes = ['kernel', 'luci-lib-', 'luci-mod-', 'ppp-mod-'];

const _driverPrefixes = [
  'kmod-',
  'ath10k',
  'ath11k',
  'mt76',
  'mt7915',
  'mt7916',
  'iwlwifi',
  'rtl',
  'mac80211',
  'wireless-',
];

PackageKind packageKindOf(String name) {
  final n = name.trim().toLowerCase();
  if (n.startsWith('kmod-') ||
      n.contains('firmware') ||
      _driverPrefixes.any(n.startsWith)) {
    return PackageKind.driver;
  }
  if (_systemExact.contains(n) || _systemPrefixes.any(n.startsWith)) {
    return PackageKind.system;
  }
  return PackageKind.app;
}

/// 已知应用/服务的人话显示名；未知包名原样返回（不臆造）。
String packageDisplayName(String name) {
  final n = name.trim().toLowerCase();
  const known = {
    'adguardhome': 'AdGuard Home',
    'adblock-fast': 'Adblock Fast',
    'tailscale': 'Tailscale',
    'openclash': 'OpenClash',
    'luci-app-openclash': 'OpenClash',
    'bandix': 'Bandix',
    'qmodem': 'QuartzModem',
    'luci-app-quartzmodem': 'QuartzModem',
    'luci-app-dashboard': 'Quartz Dashboard',
    'quartz-daemon': 'Quartz Daemon',
    'quartz-update': 'Quartz Update',
    'samba4-server': 'Samba',
    'wireguard-tools': 'WireGuard',
    'ttyd': 'ttyd',
    'zerotier': 'ZeroTier',
  };
  return known[n] ?? name;
}

/// 安全更新默认批：只包含应用与工具；系统组件与驱动另行确认。
bool isSafeUpdate(String name) => packageKindOf(name) == PackageKind.app;

/// 版本差异的紧凑展示：过长的构建哈希版本保留完整串，由详情页负责。
String packageVersionDiff(String from, String to) {
  final a = from.trim();
  final b = to.trim();
  if (a.isEmpty && b.isEmpty) return '';
  if (a.isEmpty) return b;
  if (b.isEmpty) return a;
  return '$a → $b';
}

/// 软件包来源分层（由 apk `origin` 推导；未知不臆造）。
enum PackageSource { official, quartz, thirdparty, local, unknown }

PackageSource packageSourceOf(String origin) {
  final o = origin.trim().toLowerCase();
  if (o.isEmpty) return PackageSource.unknown;
  if (o.contains('feeds/quartz') || o.contains('/quartz/')) {
    return PackageSource.quartz;
  }
  if (o.contains('feeds/thirdparty') || o.contains('/thirdparty/')) {
    return PackageSource.thirdparty;
  }
  if (o.contains('feeds/luci') ||
      o.contains('feeds/packages') ||
      o.contains('feeds/base') ||
      o.contains('feeds/routing') ||
      o.contains('feeds/telephony') ||
      o.contains('openwrt') ||
      o.contains('immortalwrt')) {
    return PackageSource.official;
  }
  if (o.startsWith('/')) return PackageSource.local;
  return PackageSource.unknown;
}

bool packageSourceIndexVerified(PackageSource source) =>
    source == PackageSource.official || source == PackageSource.quartz;

enum CuratedCategory { privacy, remote, network, storage, tools }

class CuratedApp {
  const CuratedApp({
    required this.id,
    required this.name,
    required this.packages,
    required this.category,
    required this.descZh,
    required this.descEn,
    this.aliases = const [],
  });

  final String id;
  final String name;

  /// 候选软件包名（按顺序查询；兼容不同 feed 命名）。
  final List<String> packages;
  final CuratedCategory category;
  final String descZh;
  final String descEn;
  final List<String> aliases;

  String descFor(String languageCode) =>
      languageCode.toLowerCase().startsWith('zh') ? descZh : descEn;
}

const curatedApps = [
  CuratedApp(
    id: 'adguardhome',
    name: 'AdGuard Home',
    packages: ['adguardhome', 'luci-app-adguardhome'],
    category: CuratedCategory.privacy,
    descZh: 'DNS 广告拦截与隐私保护',
    descEn: 'DNS ad blocking and privacy protection',
    aliases: ['广告拦截', 'adblock', 'dns'],
  ),
  CuratedApp(
    id: 'adblock-fast',
    name: 'Adblock Fast',
    packages: ['adblock-fast', 'luci-app-adblock-fast'],
    category: CuratedCategory.privacy,
    descZh: '轻量 DNS 广告拦截',
    descEn: 'Lightweight DNS ad blocking',
    aliases: ['广告拦截', 'adblock', 'dns'],
  ),
  CuratedApp(
    id: 'tailscale',
    name: 'Tailscale',
    packages: ['tailscale', 'luci-app-tailscale-quartz'],
    category: CuratedCategory.remote,
    descZh: '零配置远程访问与组网',
    descEn: 'Zero-config remote access and mesh VPN',
    aliases: ['远程', 'vpn', 'remote'],
  ),
  CuratedApp(
    id: 'wireguard',
    name: 'WireGuard',
    packages: ['wireguard-tools', 'luci-proto-wireguard'],
    category: CuratedCategory.remote,
    descZh: '轻量 VPN（内核支持）',
    descEn: 'Lightweight VPN with kernel support',
    aliases: ['远程', 'vpn', 'remote'],
  ),
  CuratedApp(
    id: 'openclash',
    name: 'OpenClash',
    packages: ['luci-app-openclash'],
    category: CuratedCategory.remote,
    descZh: '代理与分流',
    descEn: 'Proxy and traffic splitting',
    aliases: ['代理', 'proxy', 'clash'],
  ),
  CuratedApp(
    id: 'zerotier',
    name: 'ZeroTier',
    packages: ['zerotier', 'luci-app-zerotier'],
    category: CuratedCategory.remote,
    descZh: '虚拟局域网组网',
    descEn: 'Virtual LAN networking',
    aliases: ['远程', 'vpn', 'remote'],
  ),
  CuratedApp(
    id: 'samba',
    name: 'Samba',
    packages: ['samba4-server', 'luci-app-samba4'],
    category: CuratedCategory.storage,
    descZh: '局域网文件共享（需外置存储）',
    descEn: 'LAN file sharing (external storage recommended)',
    aliases: ['存储', '共享', 'smb', 'nas'],
  ),
  CuratedApp(
    id: 'ttyd',
    name: 'ttyd',
    packages: ['ttyd', 'luci-app-ttyd'],
    category: CuratedCategory.tools,
    descZh: '浏览器终端',
    descEn: 'Terminal in the browser',
    aliases: ['终端', 'terminal', 'ssh'],
  ),
  CuratedApp(
    id: 'htop',
    name: 'htop',
    packages: ['htop'],
    category: CuratedCategory.tools,
    descZh: '交互式进程查看器',
    descEn: 'Interactive process viewer',
    aliases: ['监控', 'process', 'monitor'],
  ),
  CuratedApp(
    id: 'bandix',
    name: 'Bandix',
    packages: ['bandix', 'luci-app-bandix'],
    category: CuratedCategory.tools,
    descZh: '流量统计与设备限速',
    descEn: 'Traffic statistics and per-device limits',
    aliases: ['监控', '流量', 'traffic', 'monitor'],
  ),
];

List<CuratedApp> filterCuratedApps({
  String query = '',
  CuratedCategory? category,
}) {
  final q = query.trim().toLowerCase();
  return [
    for (final a in curatedApps)
      if ((category == null || a.category == category) &&
          (q.isEmpty ||
              a.name.toLowerCase().contains(q) ||
              a.id.contains(q) ||
              a.packages.any((p) => p.contains(q)) ||
              a.aliases.any((x) => x.toLowerCase().contains(q)) ||
              a.descZh.contains(q) ||
              a.descEn.toLowerCase().contains(q)))
        a,
  ];
}
