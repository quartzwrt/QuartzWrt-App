import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/features/apps/package_policy.dart';

void main() {
  test('classifies system packages conservatively', () {
    for (final n in [
      'base-files',
      'dnsmasq-full',
      'hostapd-common',
      'dropbear',
      'ubus',
      'procd',
      'luci-base',
      'luci-lib-jsonc',
      'kernel',
    ]) {
      expect(packageKindOf(n), PackageKind.system, reason: n);
    }
  });

  test('classifies drivers and firmware separately', () {
    for (final n in [
      'kmod-mt7915e',
      'ath11k-firmware-wcn6855',
      'mt7916-firmware',
      'wireless-regdb',
    ]) {
      expect(packageKindOf(n), PackageKind.driver, reason: n);
    }
  });

  test('safe updates include apps only', () {
    expect(packageKindOf('luci-app-openclash'), PackageKind.app);
    expect(packageKindOf('tailscale'), PackageKind.app);
    expect(packageKindOf('bandix'), PackageKind.app);
    expect(isSafeUpdate('adguardhome'), isTrue);
    expect(isSafeUpdate('base-files'), isFalse);
    expect(isSafeUpdate('kmod-tun'), isFalse);
  });

  test('display names and version diff helpers', () {
    expect(packageDisplayName('adguardhome'), 'AdGuard Home');
    expect(packageDisplayName('unknown-pkg'), 'unknown-pkg');
    expect(packageVersionDiff('1.0', '2.0'), '1.0 → 2.0');
    expect(packageVersionDiff('', '2.0'), '2.0');
    expect(packageVersionDiff('1.0', ''), '1.0');
  });

  test('source classification and trust flags', () {
    expect(
      packageSourceOf('feeds/luci/feeds/luci/applications/luci-app-ttyd'),
      PackageSource.official,
    );
    expect(
      packageSourceOf('feeds/packages/feeds/packages/utils/ttyd'),
      PackageSource.official,
    );
    expect(
      packageSourceOf(
        'feeds/quartz/feeds/quartz/luci/applications/luci-app-quartzmodem',
      ),
      PackageSource.quartz,
    );
    expect(
      packageSourceOf(
        'feeds/thirdparty/feeds/thirdparty/net/bandix/openwrt-bandix',
      ),
      PackageSource.thirdparty,
    );
    expect(packageSourceOf('/home/user/build/foo'), PackageSource.local);
    expect(packageSourceOf(''), PackageSource.unknown);
    expect(packageSourceIndexVerified(PackageSource.official), isTrue);
    expect(packageSourceIndexVerified(PackageSource.quartz), isTrue);
    expect(packageSourceIndexVerified(PackageSource.thirdparty), isFalse);
    expect(packageSourceIndexVerified(PackageSource.unknown), isFalse);
  });

  test('curated catalog filters by category and aliases', () {
    expect(curatedApps.length, greaterThanOrEqualTo(8));
    final privacy = filterCuratedApps(category: CuratedCategory.privacy);
    expect(
      privacy.map((a) => a.id),
      containsAll(['adguardhome', 'adblock-fast']),
    );
    final byAlias = filterCuratedApps(query: '广告拦截');
    expect(byAlias.map((a) => a.id), contains('adguardhome'));
    final byRemote = filterCuratedApps(query: 'wireguard');
    expect(byRemote.map((a) => a.id), contains('wireguard'));
    expect(filterCuratedApps(query: 'zzzz'), isEmpty);
  });
}
