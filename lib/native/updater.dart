// Android 安装器 MethodChannel（WP-19 App 自更新）。
//
// 原生侧（MainActivity.kt）负责：
//   - canInstall：Android 8+ 是否允许本应用安装未知来源
//   - openInstallSettings：跳到本应用的「安装未知应用」系统设置
//   - verifyApk：解析下载的 APK，校验包名/签名证书与已安装 App 一致
//   - install：FileProvider content:// + ACTION_VIEW 拉起系统安装器
//   - abi：主 ABI（用于选择 GitHub Release 资产）
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ApkVerifyResult {
  const ApkVerifyResult({
    required this.ok,
    this.error = '',
    this.packageName = '',
    this.versionName = '',
    this.versionCode = 0,
  });

  final bool ok;
  final String error;
  final String packageName;
  final String versionName;
  final int versionCode;

  factory ApkVerifyResult.fromMap(Map<dynamic, dynamic> m) => ApkVerifyResult(
    ok: m['ok'] == true,
    error: (m['error'] as String?) ?? '',
    packageName: (m['packageName'] as String?) ?? '',
    versionName: (m['versionName'] as String?) ?? '',
    versionCode: (m['versionCode'] as num?)?.toInt() ?? 0,
  );
}

class InstallerException implements Exception {
  const InstallerException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => message;
}

abstract interface class InstallerApi {
  Future<bool> canInstall();
  Future<void> openInstallSettings();
  Future<ApkVerifyResult> verifyApk(String path);
  Future<void> install(String path);
  Future<String> abi();
}

class PlatformInstaller implements InstallerApi {
  static const MethodChannel _channel = MethodChannel('quartz/updater');

  @override
  Future<bool> canInstall() async {
    try {
      return await _channel.invokeMethod<bool>('canInstall') ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException catch (e) {
      throw InstallerException(e.code, e.message ?? 'canInstall failed');
    }
  }

  @override
  Future<void> openInstallSettings() async {
    try {
      await _channel.invokeMethod<void>('openInstallSettings');
    } on MissingPluginException {
      throw const InstallerException(
        'unsupported',
        'Installer is unavailable on this platform',
      );
    } on PlatformException catch (e) {
      throw InstallerException(
        e.code,
        e.message ?? 'openInstallSettings failed',
      );
    }
  }

  @override
  Future<ApkVerifyResult> verifyApk(String path) async {
    try {
      final m = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'verifyApk',
        {'path': path},
      );
      if (m == null) {
        return const ApkVerifyResult(ok: false, error: 'empty_result');
      }
      return ApkVerifyResult.fromMap(m);
    } on MissingPluginException {
      return const ApkVerifyResult(ok: true);
    } on PlatformException catch (e) {
      return ApkVerifyResult(ok: false, error: e.code);
    }
  }

  @override
  Future<void> install(String path) async {
    try {
      await _channel.invokeMethod<void>('install', {'path': path});
    } on MissingPluginException {
      throw const InstallerException(
        'unsupported',
        'Installer is unavailable on this platform',
      );
    } on PlatformException catch (e) {
      throw InstallerException(e.code, e.message ?? 'install failed');
    }
  }

  @override
  Future<String> abi() async {
    try {
      final v = await _channel.invokeMethod<String>('abi');
      return (v == null || v.isEmpty) ? 'arm64-v8a' : v;
    } on MissingPluginException {
      return 'arm64-v8a';
    } on PlatformException {
      return 'arm64-v8a';
    }
  }
}

final installerProvider = Provider<InstallerApi>((_) => PlatformInstaller());
