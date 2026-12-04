import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/processes.dart';

void main() {
  test('process list parse', () {
    final r = ProcessList.fromJson({
      'count': 1,
      'processes': [
        {
          'pid': 4417,
          'user': 'root',
          'vsz_kb': 1268736,
          'state': 'S',
          'command': '/usr/sbin/quartz-daemon',
        },
      ],
    });
    expect(r.processes.single.pid, 4417);
    expect(r.processes.single.vszKb, 1268736);
    expect(r.processes.single.command, '/usr/sbin/quartz-daemon');
  });
}
