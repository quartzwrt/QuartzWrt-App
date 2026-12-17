// 诊断输出解析（设计草稿 §13.3：结构化摘要 + 原始输出按需展开）。
//
// 输入是 app-api diagnostics.* 的原始 stdout；解析失败返回 null / false，
// UI 回退到原始输出，不臆造数值。
class PingSummary {
  const PingSummary({
    required this.transmitted,
    required this.received,
    required this.lossPct,
    this.minMs,
    this.avgMs,
    this.maxMs,
    this.jitterMs,
  });

  final int transmitted;
  final int received;
  final double lossPct;
  final double? minMs;
  final double? avgMs;
  final double? maxMs;
  final double? jitterMs;

  bool get reachable => received > 0 && lossPct < 100;
}

PingSummary? parsePingSummary(String output) {
  final text = output.trim();
  if (text.isEmpty) return null;
  var transmitted = 0;
  var received = 0;
  double? lossPct;

  final pkts = RegExp(
    r'(\d+)\s+packets transmitted,\s+(\d+)\s+(?:packets\s+)?received',
    caseSensitive: false,
  ).firstMatch(text);
  if (pkts != null) {
    transmitted = int.tryParse(pkts.group(1)!) ?? 0;
    received = int.tryParse(pkts.group(2)!) ?? 0;
  }
  final loss = RegExp(
    r'([\d.]+)%\s*(?:packet\s+)?loss',
    caseSensitive: false,
  ).firstMatch(text);
  if (loss != null) lossPct = double.tryParse(loss.group(1)!);

  final times = <double>[];
  for (final m in RegExp(
    r'time[=<]([\d.]+)\s*ms',
    caseSensitive: false,
  ).allMatches(text)) {
    final v = double.tryParse(m.group(1)!);
    if (v != null) times.add(v);
  }

  double? minMs;
  double? avgMs;
  double? maxMs;
  final rtt = RegExp(
    r'(?:rtt|round-trip)\s+min/avg/max(?:\s*/\s*\w+)?\s*=\s*([\d.]+)/([\d.]+)/([\d.]+)',
    caseSensitive: false,
  ).firstMatch(text);
  if (rtt != null) {
    minMs = double.tryParse(rtt.group(1)!);
    avgMs = double.tryParse(rtt.group(2)!);
    maxMs = double.tryParse(rtt.group(3)!);
  }
  if (times.isNotEmpty) {
    minMs ??= times.reduce((a, b) => a < b ? a : b);
    maxMs ??= times.reduce((a, b) => a > b ? a : b);
    avgMs ??= times.reduce((a, b) => a + b) / times.length;
    if (transmitted == 0) {
      transmitted = times.length;
      received = times.length;
    }
  }
  if (transmitted == 0 && received == 0 && times.isEmpty) {
    // 不完整输出：只有 loss% 也当作无统计
    if (lossPct == null) return null;
  }
  if (received == 0 && transmitted > 0 && lossPct == null) {
    lossPct = 100;
  }
  lossPct ??= transmitted > 0
      ? ((transmitted - received) / transmitted * 100).clamp(0, 100).toDouble()
      : 0;
  double? jitter;
  if (times.length >= 2) {
    var sum = 0.0;
    for (var i = 1; i < times.length; i++) {
      sum += (times[i] - times[i - 1]).abs();
    }
    jitter = sum / (times.length - 1);
  }
  return PingSummary(
    transmitted: transmitted,
    received: received,
    lossPct: lossPct,
    minMs: minMs,
    avgMs: avgMs,
    maxMs: maxMs,
    jitterMs: jitter,
  );
}

/// nslookup 是否拿到至少一个地址（不把错误文案当成功）。
bool nslookupResolved(String output) {
  final t = output.trim();
  if (t.isEmpty) return false;
  final lower = t.toLowerCase();
  if (lower.contains("can't resolve") ||
      lower.contains('nxdomain') ||
      lower.contains('server failed') ||
      lower.contains('timed out')) {
    return false;
  }
  return RegExp(r'Address\s*(?:\d+)?\s*:\s*[0-9a-fA-F:.]+').hasMatch(t) ||
      RegExp(r'\b\d{1,3}(?:\.\d{1,3}){3}\b').hasMatch(t);
}
