import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/format.dart';

void main() {
  test('formatBitRate: Byte/s → bit/s，与网页端 Kbps/Mbps 同口径', () {
    expect(formatBitRate(0), '0 Kbps');
    expect(formatBitRate(125), '1.0 Kbps');
    expect(formatBitRate(1125), '9.0 Kbps');
    expect(formatBitRate(2375), '19 Kbps');
    expect(formatBitRate(1000000), '8.0 Mbps');
    expect(formatBitRate(3600000), '28.8 Mbps');
  });

  test('formatBitRate: 空闲链路 <1000 bit/s 不得下标 -1 崩溃', () {
    expect(formatBitRate(0.5), '4.0 bps');
    expect(formatBitRate(10), '80 bps');
    expect(formatBitRate(50), '400 bps');
    expect(formatBitRate(124.9), '999 bps');
    for (var b = 1; b <= 200; b++) {
      expect(() => formatBitRate(b), returnsNormally);
    }
  });

  test('formatRate: 仍为 Byte/s（Bandix 设备流量/限速）', () {
    expect(formatRate(0), '0 B/s');
    expect(formatRate(1024), '1.00 KB/s');
    expect(formatRate(1536), '1.50 KB/s');
  });
}
