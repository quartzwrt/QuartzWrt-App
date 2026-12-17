import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/diagnostics.dart';

void main() {
  test('diagnostics result parse', () {
    final r = DiagnosticsResult.fromJson({
      'output': 'PING ok',
      'exit_code': 0,
      'elapsed_ms': 3003,
      'truncated': false,
    });
    expect(r.output, 'PING ok');
    expect(r.elapsedMs, 3003);
    expect(r.truncated, isFalse);
    final empty = DiagnosticsResult.fromJson(const {});
    expect(empty.output, '');
    expect(empty.exitCode, 0);
  });

  test('bufferbloat result parse', () {
    final r = BufferbloatResult.fromJson({
      'available': true,
      'completed': true,
      'target': '223.5.5.5',
      'idle_ms': 20.0,
      'download_loaded_ms': 80.0,
      'download_delta_ms': 60.0,
      'download_grade': 'C',
      'download_mbps': 14.2,
      'upload_loaded_ms': 45.0,
      'upload_delta_ms': 25.0,
      'upload_grade': 'B',
      'upload_mbps': 4.1,
      'worst_grade': 'C',
      'worst_delta_ms': 60.0,
      'suggest_sqm': true,
      'suggestion': 'enable_sqm',
      'duration_ms': 12000,
    });
    expect(r.ok, isTrue);
    expect(r.worstGrade, 'C');
    expect(r.downloadDeltaMs, 60);
    expect(r.suggestSqm, isTrue);
    final bad = BufferbloatResult.fromJson({
      'completed': false,
      'error': 'timeout',
    });
    expect(bad.ok, isFalse);
    expect(bad.error, 'timeout');
  });
}
