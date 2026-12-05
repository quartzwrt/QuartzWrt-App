// WP-19 更新逻辑单测：版本比较、资产选择、缓存/回退、固件 build id 解析。
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/github.dart';
import 'package:quartzwrt_app/features/update/update_service.dart';
import 'package:quartzwrt_app/native/updater.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGithubClient extends GithubClient {
  _FakeGithubClient(this.handler)
    : super(apiBase: 'https://github.test', mirror: '');

  final Future<GithubRelease> Function(String repo) handler;
  int calls = 0;

  @override
  Future<GithubRelease> latestRelease(String repo, {CancelToken? cancelToken}) {
    calls++;
    return handler(repo);
  }
}

class _FakeInstaller implements InstallerApi {
  @override
  Future<String> abi() async => 'arm64-v8a';

  @override
  Future<bool> canInstall() async => true;

  @override
  Future<void> install(String path) async {}

  @override
  Future<void> openInstallSettings() async {}

  @override
  Future<ApkVerifyResult> verifyApk(String path) async =>
      const ApkVerifyResult(ok: true);
}

GithubRelease _release(
  String tag, {
  List<Map<String, dynamic>>? assets,
  String body = 'notes',
}) {
  return GithubRelease.fromJson({
    'tag_name': tag,
    'name': 'QuartzWrt $tag',
    'body': body,
    'published_at': '2026-12-05T00:00:00Z',
    'html_url': 'https://github.com/quartzwrt/QuartzWrt-App/releases/tag/$tag',
    'assets':
        assets ??
        [
          {
            'name': 'app-arm64-v8a-release.apk',
            'browser_download_url':
                'https://github.com/x/releases/download/$tag/app-arm64-v8a-release.apk',
            'size': 42251412,
          },
        ],
  });
}

void main() {
  group('semver', () {
    test('parses and compares release tags', () {
      expect(compareVersions('0.10.0', 'v0.9.1'), greaterThan(0));
      expect(compareVersions('v0.2.5', 'v0.2.6'), lessThan(0));
      expect(compareVersions('0.2.5', '0.2.5'), 0);
      expect(compareVersions('20261205T101010Z-abc123', 'v0.2.5'), isNull);
      expect(compareVersions('v0.2', 'v0.2.5'), isNull);
    });

    test('prerelease sorts before release', () {
      expect(compareVersions('1.0.0-rc1', '1.0.0'), lessThan(0));
      expect(compareVersions('1.0.0', '1.0.0-rc1'), greaterThan(0));
    });

    test('firmware build id from description', () {
      expect(firmwareBuildId('QuartzWrt v0.2.5 (ImmortalWrt 25.12)'), 'v0.2.5');
      expect(
        firmwareBuildId(
          'QuartzWrt 20261205T101010Z-abc123 (ImmortalWrt 25.12)',
        ),
        '20261205T101010Z-abc123',
      );
      expect(firmwareBuildId('no version here'), isNull);
    });
  });

  group('assets and checksums', () {
    final assets = [
      const GithubAsset(name: 'app-arm64-v8a-release.apk', url: 'a'),
      const GithubAsset(name: 'app-release.apk', url: 'u'),
    ];

    test('selects exact ABI asset', () {
      expect(
        selectApkAsset(assets, 'arm64-v8a')?.name,
        'app-arm64-v8a-release.apk',
      );
    });

    test('falls back to universal, rejects wrong ABI', () {
      expect(selectApkAsset(assets, 'x86_64')?.name, 'app-release.apk');
      expect(
        selectApkAsset([
          const GithubAsset(name: 'app-arm64-v8a-release.apk', url: 'a'),
        ], 'x86_64'),
        isNull,
      );
    });

    test('parses sha256 sidecar', () {
      final h = 'a' * 64;
      expect(parseSha256('$h  app.apk\n'), h);
      expect(parseSha256('not a hash'), isNull);
    });

    test('release parses assets', () {
      final r = _release('v0.11.0');
      expect(r.tag, 'v0.11.0');
      expect(r.assets.single.size, 42251412);
      expect(r.assetNamed('app-arm64-v8a-release.apk'), isNotNull);
    });
  });

  group('UpdateService', () {
    test('app check reports update and caches', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeGithubClient((_) async => _release('v0.11.0'));
      final svc = UpdateService(
        prefs: prefs,
        client: client,
        installer: _FakeInstaller(),
      );

      final first = await svc.checkApp();
      expect(first.updateAvailable, isTrue);
      expect(first.asset?.name, 'app-arm64-v8a-release.apk');
      expect(client.calls, 1);

      final second = await svc.checkApp();
      expect(second.updateAvailable, isTrue);
      expect(client.calls, 1); // 缓存命中
    });

    test('force refresh bypasses cache', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeGithubClient((_) async => _release('v0.11.0'));
      final svc = UpdateService(
        prefs: prefs,
        client: client,
        installer: _FakeInstaller(),
      );
      await svc.checkApp();
      await svc.checkApp(force: true);
      expect(client.calls, 2);
    });

    test('falls back to stale cache when GitHub fails', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var fail = false;
      final client = _FakeGithubClient((_) async {
        if (fail) throw const GithubException('network', 'offline');
        return _release('v0.11.0');
      });
      final svc = UpdateService(
        prefs: prefs,
        client: client,
        installer: _FakeInstaller(),
      );
      await svc.checkApp();
      fail = true;
      final stale = await svc.checkApp(force: true);
      expect(stale.stale, isTrue);
      expect(stale.release.tag, 'v0.11.0');
    });

    test('firmware check compares build id', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeGithubClient((_) async => _release('v0.2.6'));
      final svc = UpdateService(
        prefs: prefs,
        client: client,
        installer: _FakeInstaller(),
      );
      final check = await svc.checkFirmware(
        'QuartzWrt v0.2.5 (ImmortalWrt 25.12)',
      );
      expect(check.currentBuildId, 'v0.2.5');
      expect(check.updateAvailable, isTrue);
    });

    test('dev firmware build cannot be compared', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeGithubClient((_) async => _release('v0.2.6'));
      final svc = UpdateService(
        prefs: prefs,
        client: client,
        installer: _FakeInstaller(),
      );
      final check = await svc.checkFirmware(
        'QuartzWrt 20261205T101010Z-abc123 (ImmortalWrt 25.12)',
      );
      expect(check.developmentBuild, isTrue);
      expect(check.updateAvailable, isFalse);
    });
  });
}
