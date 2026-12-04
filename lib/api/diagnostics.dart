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
