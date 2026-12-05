// App 自更新与固件更新检测（WP-19）。
//
// 说明：
// - App 自更新只从 GitHub Release 拉取 arm64 split APK；安装走原生 FileProvider +
//   系统 PackageInstaller（lib/native/updater.dart）。
// - 固件更新只做“检测 + 展示”，升级引导到路由器 LuCI；不新增 app-api 高危动作。
// - 检测结果按 repo 缓存在 SharedPreferences（默认 6h），降低未认证 GitHub API 限额
//   消耗；失败时回退缓存并标记 stale。
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/github.dart';
import '../../core/version.dart';
import '../../native/updater.dart';
import '../../state/app_state.dart';

/// 语义化版本（仅接受 X.Y.Z[-pre]；GitHub tag 去掉前缀 v）。
class Semver implements Comparable<Semver> {
  const Semver(this.major, this.minor, this.patch, [this.pre = '']);

  final int major;
  final int minor;
  final int patch;
  final String pre;

  static Semver? parse(String? value) {
    if (value == null) return null;
    final s = value.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final m = RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?$')
        .firstMatch(s);
    if (m == null) return null;
    return Semver(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
      m.group(4) ?? '',
    );
  }

  @override
  int compareTo(Semver other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    if (pre == other.pre) return 0;
    if (pre.isEmpty) return 1; // 正式版 > prerelease
    if (other.pre.isEmpty) return -1;
    return pre.compareTo(other.pre);
  }

  bool operator <(Semver other) => compareTo(other) < 0;
  bool operator >(Semver other) => compareTo(other) > 0;

  @override
  String toString() => '$major.$minor.$patch${pre.isEmpty ? '' : '-$pre'}';
}

/// 比较两个版本串；任一非法返回 null。
int? compareVersions(String a, String b) {
  final va = Semver.parse(a);
  final vb = Semver.parse(b);
  if (va == null || vb == null) return null;
  return va.compareTo(vb);
}

/// 从 `/etc/quartz-release` 的描述里提取 build id（`QuartzWrt v0.2.5 (…)`）。
String? firmwareBuildId(String description) {
  final m = RegExp(r'QuartzWrt\s+([^\s(]+)').firstMatch(description);
  return m?.group(1);
}

/// 选择 GitHub Release 里的 APK 资产（只接受本 ABI 或 universal）。
GithubAsset? selectApkAsset(List<GithubAsset> assets, String abi) {
  final a = abi.trim().toLowerCase();
  if (a.isNotEmpty) {
    for (final x in assets) {
      if (x.name == 'app-$a-release.apk') return x;
    }
  }
  for (final x in assets) {
    if (x.name == 'app-release.apk') return x;
  }
  return null;
}

/// 解析 `.sha256` 资产：取第一个 64 位 hex（忽略文件名/换行）。
String? parseSha256(String text) {
  final m = RegExp(r'\b([0-9a-fA-F]{64})\b').firstMatch(text);
  return m?.group(1)?.toLowerCase();
}

Future<String> sha256OfFile(File file) async {
  final digest = await sha256.bind(file.openRead()).first;
  return digest.toString();
}

class UpdateSettings {
  static const String apiBaseKey = 'qz.update.apiBase';
  static const String mirrorKey = 'qz.update.mirror';

  static String apiBase(SharedPreferences prefs) {
    final v = (prefs.getString(apiBaseKey) ?? '').trim();
    if (v.isEmpty || !(v.startsWith('https://') || v.startsWith('http://'))) {
      return kGithubApiBase;
    }
    return v;
  }

  static String mirror(SharedPreferences prefs) =>
      (prefs.getString(mirrorKey) ?? '').trim();

  static Future<void> save(
    SharedPreferences prefs, {
    required String apiBase,
    required String mirror,
  }) async {
    final api = apiBase.trim();
    if (api.isEmpty ||
        !(api.startsWith('https://') || api.startsWith('http://'))) {
      await prefs.remove(apiBaseKey);
    } else {
      await prefs.setString(apiBaseKey, api);
    }
    final m = mirror.trim();
    if (m.isEmpty) {
      await prefs.remove(mirrorKey);
    } else {
      await prefs.setString(mirrorKey, m);
    }
  }
}

class ReleaseFetch {
  const ReleaseFetch({
    required this.release,
    required this.stale,
    this.fetchedAt,
  });

  final GithubRelease release;
  final bool stale;
  final DateTime? fetchedAt;
}

class AppUpdateCheck {
  const AppUpdateCheck({
    required this.currentVersion,
    required this.currentBuild,
    required this.fetch,
    this.asset,
    this.comparison,
  });

  final String currentVersion;
  final String currentBuild;
  final ReleaseFetch fetch;
  final GithubAsset? asset;

  /// <0 有新版本，0 已最新，>0 本地较新，null 无法比较。
  final int? comparison;

  GithubRelease get release => fetch.release;
  bool get updateAvailable => comparison != null && comparison! < 0;
  bool get ahead => comparison != null && comparison! > 0;
  bool get upToDate => comparison == 0;
  bool get stale => fetch.stale;
}

class FirmwareUpdateCheck {
  const FirmwareUpdateCheck({
    required this.currentBuildId,
    required this.fetch,
    this.comparison,
  });

  final String currentBuildId;
  final ReleaseFetch fetch;

  /// <0 有新版本，0 已最新，>0 本地较新，null 无法比较（开发构建）。
  final int? comparison;

  GithubRelease get release => fetch.release;
  bool get updateAvailable => comparison != null && comparison! < 0;
  bool get ahead => comparison != null && comparison! > 0;
  bool get upToDate => comparison == 0;
  bool get developmentBuild => comparison == null;
  bool get stale => fetch.stale;
}

class UpdateException implements Exception {
  const UpdateException(this.code, [this.message = '']);

  final String code;
  final String message;

  @override
  String toString() => message.isEmpty ? code : message;
}

class UpdateService {
  UpdateService({
    required this.prefs,
    required this.client,
    required this.installer,
    Dio? downloader,
  }) : _downloader =
           downloader ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(minutes: 10),
               followRedirects: true,
             ),
           );

  final SharedPreferences prefs;
  final GithubClient client;
  final InstallerApi installer;
  final Dio _downloader;

  static const Duration cacheTtl = Duration(hours: 6);
  static const String _cachePrefix = 'qz.gh.release.';

  Future<ReleaseFetch> _release(String repo, {required bool force}) async {
    final rawKey = '$_cachePrefix$repo';
    final atKey = '$_cachePrefix$repo.at';

    GithubRelease? cached;
    DateTime? cachedAt;
    final raw = prefs.getString(rawKey);
    final at = prefs.getInt(atKey) ?? 0;
    if (raw != null && at > 0) {
      try {
        cached = GithubRelease.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
        cachedAt = DateTime.fromMillisecondsSinceEpoch(at);
      } catch (_) {
        cached = null;
      }
    }

    if (!force && cached != null && cachedAt != null) {
      final age = DateTime.now().difference(cachedAt);
      if (age.isNegative || age < cacheTtl) {
        return ReleaseFetch(release: cached, stale: false, fetchedAt: cachedAt);
      }
    }

    try {
      final rel = await client.latestRelease(repo);
      final now = DateTime.now();
      await prefs.setString(rawKey, jsonEncode(rel.raw));
      await prefs.setInt(atKey, now.millisecondsSinceEpoch);
      return ReleaseFetch(release: rel, stale: false, fetchedAt: now);
    } catch (_) {
      if (cached != null) {
        return ReleaseFetch(release: cached, stale: true, fetchedAt: cachedAt);
      }
      rethrow;
    }
  }

  Future<AppUpdateCheck> checkApp({bool force = false}) async {
    final fetch = await _release(kAppRepo, force: force);
    String abi = 'arm64-v8a';
    try {
      abi = await installer.abi();
    } catch (_) {}
    return AppUpdateCheck(
      currentVersion: kAppVersion,
      currentBuild: kAppBuild,
      fetch: fetch,
      asset: selectApkAsset(fetch.release.assets, abi),
      comparison: compareVersions(kAppVersion, fetch.release.tag),
    );
  }

  Future<FirmwareUpdateCheck> checkFirmware(
    String description, {
    bool force = false,
  }) async {
    final fetch = await _release(kFirmwareRepo, force: force);
    final build = firmwareBuildId(description) ?? '';
    return FirmwareUpdateCheck(
      currentBuildId: build,
      fetch: fetch,
      comparison: compareVersions(build, fetch.release.tag),
    );
  }

  /// 下载 APK；可选校验 `.sha256` 资产与原生包名/签名，返回本地路径。
  Future<String> downloadApk(
    AppUpdateCheck check, {
    CancelToken? cancelToken,
    void Function(int received, int total)? onProgress,
  }) async {
    final rel = check.release;
    final asset = check.asset;
    if (asset == null) {
      throw const UpdateException(
        'no_asset',
        'No APK asset for this device ABI',
      );
    }

    final tmp = await getTemporaryDirectory();
    final dir = Directory('${tmp.path}/updates');
    try {
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
    await dir.create(recursive: true);

    final name = asset.name.replaceAll('/', '_');
    final file = File('${dir.path}/$name');
    try {
      await _downloader.download(
        client.assetUrl(asset),
        file.path,
        cancelToken: cancelToken,
        onReceiveProgress: onProgress,
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw const UpdateException('cancelled', 'Download cancelled');
      }
      throw UpdateException('download_failed', e.message ?? 'Download failed');
    }

    final shaAsset = rel.assetNamed('${asset.name}.sha256');
    if (shaAsset != null) {
      final expected = await _fetchSha(shaAsset);
      if (expected != null) {
        final actual = await sha256OfFile(file);
        if (actual != expected) {
          try {
            await file.delete();
          } catch (_) {}
          throw const UpdateException(
            'sha_mismatch',
            'Downloaded APK checksum mismatch',
          );
        }
      }
    }

    final verify = await installer.verifyApk(file.path);
    if (!verify.ok) {
      try {
        await file.delete();
      } catch (_) {}
      throw UpdateException(
        verify.error.isEmpty ? 'signature_mismatch' : verify.error,
        'APK verification failed',
      );
    }
    return file.path;
  }

  Future<String?> _fetchSha(GithubAsset asset) async {
    try {
      final res = await _downloader.get<String>(
        client.assetUrl(asset),
        options: Options(responseType: ResponseType.plain),
      );
      return parseSha256(res.data ?? '');
    } catch (_) {
      return null;
    }
  }

  Future<bool> canInstall() => installer.canInstall();
  Future<void> openInstallSettings() => installer.openInstallSettings();
  Future<void> install(String path) => installer.install(path);
}

final githubClientProvider = Provider<GithubClient>((ref) {
  final prefs = ref.watch(prefsProvider);
  return GithubClient(
    apiBase: UpdateSettings.apiBase(prefs),
    mirror: UpdateSettings.mirror(prefs),
  );
});

final updateServiceProvider = Provider<UpdateService>((ref) {
  return UpdateService(
    prefs: ref.watch(prefsProvider),
    client: ref.watch(githubClientProvider),
    installer: ref.watch(installerProvider),
  );
});

class AppUpdateController extends AsyncNotifier<AppUpdateCheck> {
  @override
  Future<AppUpdateCheck> build() {
    return ref.watch(updateServiceProvider).checkApp();
  }

  Future<void> refresh({bool force = true}) async {
    final service = ref.read(updateServiceProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => service.checkApp(force: force));
  }
}

final appUpdateControllerProvider =
    AsyncNotifierProvider<AppUpdateController, AppUpdateCheck>(
      AppUpdateController.new,
    );
