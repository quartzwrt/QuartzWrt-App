// M3 网络诊断：ping / traceroute / nslookup（app-api diagnostics.*）。
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/token_manager.dart';
import '../state/app_state.dart';

class DiagnosticsResult {
  const DiagnosticsResult({
    this.output = '',
    this.exitCode = 0,
    this.elapsedMs = 0,
    this.truncated = false,
  });

  final String output;
  final int exitCode;
  final int elapsedMs;
  final bool truncated;

  factory DiagnosticsResult.fromJson(Map<String, dynamic> j) =>
      DiagnosticsResult(
        output: (j['output'] as String?) ?? '',
        exitCode: (j['exit_code'] as num?)?.toInt() ?? 0,
        elapsedMs: (j['elapsed_ms'] as num?)?.toInt() ?? 0,
        truncated: j['truncated'] == true,
      );
}

/// Bufferbloat / SQM 评估（app-api `diagnostics.bufferbloat`）。
class BufferbloatResult {
  const BufferbloatResult({
    this.available = true,
    this.ok = false,
    this.target = '',
    this.idleMs = 0,
    this.downloadLoadedMs = 0,
    this.downloadDeltaMs = 0,
    this.downloadGrade = '',
    this.downloadMbps = 0,
    this.uploadLoadedMs = 0,
    this.uploadDeltaMs = 0,
    this.uploadGrade = '',
    this.uploadMbps = 0,
    this.worstGrade = '',
    this.worstDeltaMs = 0,
    this.suggestSqm = false,
    this.suggestion = '',
    this.durationMs = 0,
    this.error = '',
  });

  final bool available;
  final bool ok;
  final String target;
  final double idleMs;
  final double downloadLoadedMs;
  final double downloadDeltaMs;
  final String downloadGrade;
  final double downloadMbps;
  final double uploadLoadedMs;
  final double uploadDeltaMs;
  final String uploadGrade;
  final double uploadMbps;
  final String worstGrade;
  final double worstDeltaMs;
  final bool suggestSqm;
  final String suggestion;
  final int durationMs;
  final String error;

  factory BufferbloatResult.fromJson(Map<String, dynamic> j) =>
      BufferbloatResult(
        available: j['available'] != false,
        ok: j['completed'] == true || j['ok'] == true,
        target: (j['target'] as String?) ?? '',
        idleMs: (j['idle_ms'] as num?)?.toDouble() ?? 0,
        downloadLoadedMs: (j['download_loaded_ms'] as num?)?.toDouble() ?? 0,
        downloadDeltaMs: (j['download_delta_ms'] as num?)?.toDouble() ?? 0,
        downloadGrade: (j['download_grade'] as String?) ?? '',
        downloadMbps: (j['download_mbps'] as num?)?.toDouble() ?? 0,
        uploadLoadedMs: (j['upload_loaded_ms'] as num?)?.toDouble() ?? 0,
        uploadDeltaMs: (j['upload_delta_ms'] as num?)?.toDouble() ?? 0,
        uploadGrade: (j['upload_grade'] as String?) ?? '',
        uploadMbps: (j['upload_mbps'] as num?)?.toDouble() ?? 0,
        worstGrade: (j['worst_grade'] as String?) ?? '',
        worstDeltaMs: (j['worst_delta_ms'] as num?)?.toDouble() ?? 0,
        suggestSqm: j['suggest_sqm'] == true,
        suggestion: (j['suggestion'] as String?) ?? '',
        durationMs: (j['duration_ms'] as num?)?.toInt() ?? 0,
        error: (j['error'] as String?) ?? '',
      );
}

class DiagnosticsClient {
  const DiagnosticsClient(this._tm);
  final TokenManager _tm;

  Future<DiagnosticsResult> ping(String host, {int count = 4}) async {
    final r = await _tm.call('diagnostics.ping', {
      'host': host,
      'count': count,
      'timeout': 3,
    });
    return _parse(r);
  }

  /// Bufferbloat / SQM 加载测试（路由器端下载 10MB + 上传 2MB，约 10–20s）。
  Future<BufferbloatResult> bufferbloat() async {
    final r = await _tm.callWithTimeout(
      'diagnostics.bufferbloat',
      const {},
      const Duration(seconds: 48),
    );
    if (!r.ok) {
      return BufferbloatResult(
        ok: false,
        error: r.error?.detail?.isNotEmpty == true
            ? r.error!.detail!
            : (r.error?.message ?? 'bufferbloat failed'),
      );
    }
    return BufferbloatResult.fromJson(r.data);
  }

  Future<DiagnosticsResult> traceroute(String host, {int maxHops = 12}) async {
    final r = await _tm.call('diagnostics.traceroute', {
      'host': host,
      'max_hops': maxHops,
    });
    return _parse(r);
  }

  Future<DiagnosticsResult> nslookup(String host, {String? server}) async {
    final r = await _tm.call('diagnostics.nslookup', {
      'host': host,
      if (server != null && server.isNotEmpty) 'server': server,
    });
    return _parse(r);
  }

  DiagnosticsResult _parse(dynamic r) {
    if (!r.ok) {
      return DiagnosticsResult(output: r.error?.message ?? 'failed');
    }
    return DiagnosticsResult.fromJson(r.data);
  }
}

final diagnosticsClientProvider = Provider<DiagnosticsClient?>((ref) {
  final tm = ref.watch(tokenManagerProvider);
  return tm == null ? null : DiagnosticsClient(tm);
});
