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
}
