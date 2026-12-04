// M5 只读进程表（app-api system.processes）。
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/token_manager.dart';
import '../state/app_state.dart';

class ProcessInfo {
  const ProcessInfo({
    this.pid = 0,
    this.user = '',
    this.vszKb = 0,
    this.state = '',
    this.command = '',
  });

  final int pid;
  final String user;
  final int vszKb;
  final String state;
  final String command;

  factory ProcessInfo.fromJson(Map<String, dynamic> j) => ProcessInfo(
    pid: (j['pid'] as num?)?.toInt() ?? 0,
    user: (j['user'] as String?) ?? '',
    vszKb: (j['vsz_kb'] as num?)?.toInt() ?? 0,
    state: (j['state'] as String?) ?? '',
    command: (j['command'] as String?) ?? '',
  );
}

class ProcessList {
  const ProcessList({this.processes = const []});
  final List<ProcessInfo> processes;

  factory ProcessList.fromJson(Map<String, dynamic> j) => ProcessList(
    processes: (j['processes'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ProcessInfo.fromJson)
        .toList(growable: false),
  );
}

class ProcessesClient {
  const ProcessesClient(this._tm);
  final TokenManager _tm;

  Future<ProcessList> list() async {
    final r = await _tm.call('system.processes');
    if (!r.ok) throw Exception(r.error?.message ?? 'processes failed');
    return ProcessList.fromJson(r.data);
  }
}

final processesClientProvider = Provider<ProcessesClient?>((ref) {
  final tm = ref.watch(tokenManagerProvider);
  return tm == null ? null : ProcessesClient(tm);
});
