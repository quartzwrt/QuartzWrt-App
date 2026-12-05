// GitHub Releases 客户端（WP-19）：App 自更新与固件更新检测共用。
//
// 与 api/client.dart 的 router 客户端完全分离：这里走公网 api.github.com，
// 不做证书 pin；镜像/代理地址由设置页写入 SharedPreferences（UpdateSettings）。
import 'package:dio/dio.dart';

import '../core/version.dart';

const String kGithubApiBase = 'https://api.github.com';
const String kAppRepo = 'quartzwrt/QuartzWrt-App';
const String kFirmwareRepo = 'quartzwrt/QuartzWrt-Builder';

class GithubAsset {
  const GithubAsset({required this.name, required this.url, this.size = 0});

  final String name;
  final String url;
  final int size;

  factory GithubAsset.fromJson(Map<String, dynamic> j) => GithubAsset(
    name: (j['name'] as String?) ?? '',
    url: (j['browser_download_url'] as String?) ?? '',
    size: (j['size'] as num?)?.toInt() ?? 0,
  );
}

class GithubRelease {
  const GithubRelease({
    required this.tag,
    required this.name,
    required this.body,
    required this.publishedAt,
    required this.htmlUrl,
    required this.assets,
    required this.raw,
  });

  final String tag;
  final String name;
  final String body;
  final String publishedAt;
  final String htmlUrl;
  final List<GithubAsset> assets;

  /// 原始 JSON，供缓存原样落盘/恢复。
  final Map<String, dynamic> raw;

  factory GithubRelease.fromJson(Map<String, dynamic> j) => GithubRelease(
    tag: (j['tag_name'] as String?) ?? '',
    name: (j['name'] as String?) ?? '',
    body: (j['body'] as String?) ?? '',
    publishedAt: (j['published_at'] as String?) ?? '',
    htmlUrl: (j['html_url'] as String?) ?? '',
    assets: ((j['assets'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => GithubAsset.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false),
    raw: j,
  );

  GithubAsset? assetNamed(String name) {
    for (final a in assets) {
      if (a.name == name) return a;
    }
    return null;
  }
}

/// GitHub 请求错误（kind 供 UI 本地化）。
class GithubException implements Exception {
  const GithubException(this.kind, this.message, {this.status});

  final String kind;
  final String message;
  final int? status;

  factory GithubException.fromDio(DioException e) {
    final status = e.response?.statusCode;
    final remain = e.response?.headers.value('x-ratelimit-remaining');
    if (status == 403 && remain == '0') {
      return const GithubException(
        'rate_limited',
        'GitHub API rate limit exceeded',
        status: 403,
      );
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const GithubException('timeout', 'GitHub request timed out');
      case DioExceptionType.connectionError:
        return const GithubException('network', 'Cannot reach GitHub');
      default:
        break;
    }
    if (status == 404) {
      return const GithubException(
        'not_found',
        'Release not found',
        status: 404,
      );
    }
    return GithubException(
      'http',
      e.message ?? 'GitHub request failed',
      status: status,
    );
  }

  @override
  String toString() => message;
}

class GithubClient {
  GithubClient({Dio? dio, String apiBase = kGithubApiBase, String mirror = ''})
    : apiBase = apiBase.trim().isEmpty ? kGithubApiBase : apiBase.trim(),
      mirror = mirror.trim(),
      _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 30),
              sendTimeout: const Duration(seconds: 12),
              followRedirects: true,
              headers: const {
                'Accept': 'application/vnd.github+json',
                'User-Agent': 'QuartzWrt-App/$kAppVersion',
              },
            ),
          );

  final String apiBase;
  final String mirror;
  final Dio _dio;

  String get _base => apiBase.replaceFirst(RegExp(r'/+$'), '');

  /// Releases/latest（不含 prerelease/draft）。
  Future<GithubRelease> latestRelease(
    String repo, {
    CancelToken? cancelToken,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '$_base/repos/$repo/releases/latest',
        options: Options(
          headers: const {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'QuartzWrt-App/$kAppVersion',
            'X-GitHub-Api-Version': '2022-11-28',
          },
        ),
        cancelToken: cancelToken,
      );
      final data = res.data;
      if (data == null) {
        throw const GithubException(
          'invalid_response',
          'Empty GitHub response',
        );
      }
      return GithubRelease.fromJson(data);
    } on DioException catch (e) {
      throw GithubException.fromDio(e);
    }
  }

  /// 资产下载地址（可加镜像前缀；支持 `%s` 占位）。
  String assetUrl(GithubAsset asset) {
    if (mirror.isEmpty) return asset.url;
    if (mirror.contains('%s')) return mirror.replaceAll('%s', asset.url);
    return '$mirror${asset.url}';
  }
}
