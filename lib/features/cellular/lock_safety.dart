// 蜂窝锁定安全流纯逻辑（设计草稿 §13.1 / §14.3）：
// - 频段锁定：解析 get_lockband 能力/当前锁定、构造 canonical set_lockband 参数；
// - 小区锁定：解析 get_neighborcell 当前状态、构造 set_neighborcell 参数与回滚参数；
// - 健康检查：从快照判断模组是否仍注册且数据连接在线（失联/超时→回滚）。
import 'dart:convert';

import '../../api/cellular.dart';
import '../../api/models.dart';
import 'qmodem_client.dart';

class BandOption {
  const BandOption({required this.id, required this.name});
  final String id;
  final String name;
}

class BandClassState {
  const BandClassState({
    required this.bandClass,
    required this.available,
    required this.locked,
  });

  final String bandClass;
  final List<BandOption> available;
  final List<String> locked;

  bool get isLocked => locked.isNotEmpty;
}

List<String> sortedBandIds(Iterable<String> ids) {
  final set = <String>{};
  for (final raw in ids) {
    final s = raw.trim();
    if (s.isNotEmpty) set.add(s);
  }
  final out = set.toList();
  out.sort((a, b) {
    final ia = int.tryParse(a);
    final ib = int.tryParse(b);
    if (ia != null && ib != null) return ia.compareTo(ib);
    return a.compareTo(b);
  });
  return out;
}

Map<String, BandClassState> parseLockband(QmodemReadResult r) {
  if (!r.ok) return const {};
  final root = r.map['lockband'] is Map<String, dynamic>
      ? r.map['lockband'] as Map<String, dynamic>
      : r.map;
  final out = <String, BandClassState>{};
  for (final cls in const ['UMTS', 'LTE', 'NR']) {
    final raw = root[cls];
    if (raw is! Map) continue;
    final availRaw = raw['available_band'];
    final available = <BandOption>[];
    if (availRaw is List) {
      for (final e in availRaw) {
        if (e is Map) {
          final id = '${e['band_id'] ?? ''}'.trim();
          final name = '${e['band_name'] ?? ''}'.trim();
          if (id.isNotEmpty) {
            available.add(BandOption(id: id, name: name.isEmpty ? id : name));
          }
        }
      }
    }
    final lockedRaw = raw['lock_band'];
    final locked = <String>[];
    if (lockedRaw is List) {
      for (final e in lockedRaw) {
        final s = '$e'.trim();
        if (s.isNotEmpty) locked.add(s);
      }
    } else if (lockedRaw is String && lockedRaw.trim().isNotEmpty) {
      for (final s in lockedRaw.split(',')) {
        final v = s.trim();
        if (v.isNotEmpty) locked.add(v);
      }
    }
    final availIds = available.map((e) => e.id).toSet();
    var lockedNorm = sortedBandIds(locked);
    // 上游（Fibocom GTACT）把「全部可用频段」也表示为 lock_band=全部；
    // 与 auto/解锁语义等价，归一为空集合，避免把未锁定显示成已锁定。
    if (availIds.isNotEmpty && lockedNorm.toSet().containsAll(availIds)) {
      lockedNorm = const [];
    }
    out[cls] = BandClassState(
      bandClass: cls,
      available: available,
      locked: lockedNorm,
    );
  }
  return out;
}

String bandLockParamsJson(String bandClass, Iterable<String> bands) =>
    jsonEncode({
      'band_class': bandClass,
      'lock_band': sortedBandIds(bands).join(','),
    });

/// 选定频段是否与当前锁定集合一致（用于脏检查/读回比较）。
bool bandLockMatches(BandClassState? state, Iterable<String> target) {
  final want = sortedBandIds(target);
  final have = sortedBandIds(state?.locked ?? const []);
  if (want.length != have.length) return false;
  for (var i = 0; i < want.length; i++) {
    if (want[i] != have[i]) return false;
  }
  return true;
}

class CellLockState {
  const CellLockState({
    this.locked = false,
    this.rat = '',
    this.lockType = '',
    this.arfcn = '',
    this.pci = '',
    this.scs = '',
    this.band = '',
    this.bootHookEnabled = false,
  });

  final bool locked;
  final String rat; // NR / LTE / WCDMA / ''
  final String lockType; // pci / arfcn
  final String arfcn;
  final String pci;
  final String scs;
  final String band;
  final bool bootHookEnabled;
}

CellLockState parseCellLock(QmodemReadResult r) {
  if (!r.ok) return const CellLockState();
  dynamic root = r.map;
  if (root['neighborcell'] is Map) root = root['neighborcell'];
  final lockRaw = root is Map ? root['lockcell_status'] : null;
  final bootRaw = root is Map ? root['lockcell_boot_hook'] : null;
  final lock = lockRaw is Map ? lockRaw : const {};
  String s(dynamic v) => v == null ? '' : '$v'.trim();
  final status = s(lock['Status'] ?? lock['status']).toLowerCase();
  final locked = status == 'lock' || status == 'locked' || status == '1';
  var rat = s(lock['Rat'] ?? lock['rat']).toUpperCase();
  rat = switch (rat) {
    '1' || '11' || '12' => 'NR',
    '7' => 'LTE',
    '2' => 'WCDMA',
    _ => rat,
  };
  return CellLockState(
    locked: locked,
    rat: rat,
    lockType: s(lock['Lock Type'] ?? lock['lock_type']),
    arfcn: s(lock['ARFCN'] ?? lock['arfcn']),
    pci: s(lock['PCI'] ?? lock['pci']),
    scs: s(lock['SCS'] ?? lock['scs']),
    band: s(lock['NR BAND'] ?? lock['band']),
    bootHookEnabled: bootRaw is Map && bootRaw['enabled'] == true,
  );
}

class CellLockRequest {
  const CellLockRequest({
    required this.rat,
    required this.pci,
    required this.arfcn,
    this.band = '',
    this.scs = '',
  });

  final String rat; // "1" = NR, "0" = LTE
  final String pci;
  final String arfcn;
  final String band;
  final String scs;

  String get ratLabel => rat == '1' ? 'NR' : 'LTE';

  Map<String, String> params({String enBootHook = '0'}) => {
    'rat': rat,
    'pci': pci,
    'arfcn': arfcn,
    'band': band,
    'scs': scs,
    'en_boot_hook': enBootHook,
  };

  String toJson({String enBootHook = '0'}) =>
      jsonEncode(params(enBootHook: enBootHook));
}

Map<String, String> cellUnlockParams() => const {
  'rat': '0',
  'pci': '',
  'arfcn': '',
  'band': '',
  'scs': '',
  'en_boot_hook': '0',
};

String cellUnlockParamsJson() => jsonEncode(cellUnlockParams());

/// 回滚目标：原状态已锁 → 重新锁定原小区；未锁 → 解锁。
String cellLockRollbackJson(CellLockState prev) {
  if (!prev.locked || prev.arfcn.isEmpty) return cellUnlockParamsJson();
  final rat = prev.rat == 'NR' ? '1' : '0';
  return jsonEncode({
    'rat': rat,
    'pci': prev.pci,
    'arfcn': prev.arfcn,
    'band': prev.rat == 'NR' ? prev.band : '',
    'scs': prev.scs,
    'en_boot_hook': '0',
  });
}

bool cellLockMatches(CellLockState s, CellLockRequest r) {
  if (!s.locked) return false;
  if (s.arfcn != r.arfcn) return false;
  if (r.pci.isNotEmpty && s.pci.isNotEmpty && s.pci != r.pci) return false;
  final wantRat = r.rat == '1' ? 'NR' : 'LTE';
  if (s.rat.isNotEmpty && s.rat != wantRat) return false;
  return true;
}

/// set_neighborcell 响应里的错误串（空 = 成功）。
String? cellLockApplyError(QmodemReadResult r, {required bool isUnlock}) {
  if (!r.ok) return r.message.isEmpty ? 'action failed' : r.message;
  final root = r.map;
  final res = root['result'] is Map ? root['result'] : root;
  final v = '${(res as Map)['setlockcell'] ?? ''}';
  if (v.toUpperCase().contains('ERROR')) return v;
  if (isUnlock) return null;
  if (root['error'] != null) return '${root['error']}';
  return null;
}

/// 模组是否仍注册且数据连接在线（健康检查；不依赖其他状态）。
bool cellularHealthy(Snapshot? snap, String modemId) {
  final c = snap?.cellular;
  if (c == null || !c.shown) return false;
  CellularModem? m;
  for (final x in c.modems) {
    if (x.id == modemId) m = x;
  }
  if (m == null) return false;
  if (!m.registered) return false;
  if (m.dial != null && m.dial!.running == false) return false;
  final cs = m.connectStatus.trim().toLowerCase();
  if (cs == 'no' || cs == 'disconnected') return false;
  return true;
}

/// FM350/FM150 等厂商差异提示（qmodem 已做方言翻译，App 只负责提示）。
bool modemLikelyNeedsResetForCellLock(String model, String vendor) {
  final s = '${model.toUpperCase()} ${vendor.toUpperCase()}';
  return s.contains('FM350');
}
