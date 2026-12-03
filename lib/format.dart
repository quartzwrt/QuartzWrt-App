// 展示格式化（tabular 数字语义；单位 ≤4 字符，与 Web 端口径一致）。
import 'package:intl/intl.dart';

final _int = NumberFormat('#,###');

String formatCount(num n) => _int.format(n);

/// 字节：B/KB/MB/GB（两位有效小数，去除多余 0）。
String formatBytes(num bytes) {
  if (bytes < 1024) return '${bytes.round()} B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var v = bytes.toDouble();
  var u = -1;
  while (v >= 1024 && u < units.length - 1) {
    v /= 1024;
    u++;
  }
  return '${_trim(v)} ${units[u]}';
}

/// 速率：字节/秒（Bandix 设备流量、限速值；与网页端 Bandix 列同口径）。
String formatRate(num bps) => '${formatBytes(bps)}/s';

/// 链路速率：字节/秒 → bit/s（WAN / 蜂窝拨号；与网页端 Kbps/Mbps 同口径）。
///
/// 契约里的 `rx_bps`/`tx_bps` 是 **Byte/s**；网页端展示时换算成 bit/s。
String formatBitRate(num bytesPerSec) {
  final bps = bytesPerSec * 8;
  if (bps <= 0) return '0 Kbps';
  const units = ['bps', 'Kbps', 'Mbps', 'Gbps'];
  var v = bps.toDouble();
  // 从 bps 起算：空闲链路可能低于 1000 bit/s，不能把下标留在 -1。
  var i = 0;
  while (v >= 1000 && i < units.length - 1) {
    v /= 1000;
    i++;
  }
  final text = v >= 100
      ? v.toStringAsFixed(0)
      : (v >= 10
            ? v.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '')
            : v.toStringAsFixed(1));
  return '$text ${units[i]}';
}

String _trim(double v) {
  if (v >= 100) return v.toStringAsFixed(0);
  if (v >= 10) return v.toStringAsFixed(1);
  return v.toStringAsFixed(2);
}

/// 百分比（一位小数）。
String formatPct(num pct) => '${(pct * 10).round() / 10}%';

/// 温度（无传感器 → null 由调用方展示「不可用」）。
String formatTemp(num? c) => c == null ? '' : '${(c * 10).round() / 10} °C';

/// IP 打码（与 Dashboard `maskIp` 同口径）：IPv4 保留前两段，IPv6 保留前两组；
/// 去掉 CIDR 后缀。点击展开/收起由 `QzIpValue` 负责。
String maskIp(String addr) {
  final raw = addr.trim().split('/').first;
  if (raw.isEmpty) return '';
  if (raw.contains(':')) {
    final parts = raw.split(':').where((p) => p.isNotEmpty).toList();
    return parts.length >= 2 ? '${parts[0]}:${parts[1]}:*:*:*:*:*:*' : raw;
  }
  final parts = raw.split('.');
  return parts.length == 4 ? '${parts[0]}.${parts[1]}.*.*' : raw;
}

/// uptime 拆解（天/时/分）——组合文案走 l10n。
(int days, int hours, int minutes) uptimeParts(int seconds) {
  final d = seconds ~/ 86400;
  final h = (seconds % 86400) ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  return (d, h, m);
}

/// 相对时间（「刚刚 / N 分钟前 / N 小时前」）——文案由调用方映射。
(String unit, int value) relativeTime(int epochSeconds, {DateTime? now}) {
  final n = (now ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
  final diff = (n - epochSeconds).clamp(0, 1 << 31);
  if (diff < 60) return ('now', diff);
  if (diff < 3600) return ('min', diff ~/ 60);
  if (diff < 86400) return ('hour', diff ~/ 3600);
  return ('day', diff ~/ 86400);
}
