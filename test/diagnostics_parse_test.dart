import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/features/router/diagnostics_parse.dart';

void main() {
  test('parsePingSummary busybox style', () {
    const out = '''
PING 1.1.1.1 (1.1.1.1): 56 data bytes
64 bytes from 1.1.1.1: seq=0 ttl=57 time=12.400 ms
64 bytes from 1.1.1.1: seq=1 ttl=57 time=15.600 ms
64 bytes from 1.1.1.1: seq=2 ttl=57 time=11.000 ms

--- 1.1.1.1 ping statistics ---
3 packets transmitted, 3 packets received, 0% packet loss
round-trip min/avg/max = 11.000/13.000/15.600 ms
''';
    final p = parsePingSummary(out)!;
    expect(p.transmitted, 3);
    expect(p.received, 3);
    expect(p.lossPct, 0);
    expect(p.minMs, 11);
    expect(p.avgMs, 13);
    expect(p.maxMs, 15.6);
    expect(p.jitterMs, closeTo(3.9, .01));
    expect(p.reachable, isTrue);
  });

  test('parsePingSummary computes stats when summary line missing', () {
    const out = '''
64 bytes from 10.0.0.1: seq=0 ttl=64 time=1.0 ms
64 bytes from 10.0.0.1: seq=1 ttl=64 time=3.0 ms
''';
    final p = parsePingSummary(out)!;
    expect(p.transmitted, 2);
    expect(p.received, 2);
    expect(p.avgMs, 2);
    expect(p.lossPct, 0);
  });

  test('parsePingSummary handles total loss and garbage', () {
    final p = parsePingSummary(
      '1 packets transmitted, 0 packets received, 100% packet loss',
    )!;
    expect(p.reachable, isFalse);
    expect(p.lossPct, 100);
    expect(parsePingSummary(''), isNull);
    expect(parsePingSummary('command not found'), isNull);
  });

  test('nslookupResolved distinguishes addresses from errors', () {
    expect(
      nslookupResolved(
        'Server:    223.5.5.5\nAddress:   223.5.5.5\n\nName:      www.qq.com\nAddress 1: 121.14.77.221\n',
      ),
      isTrue,
    );
    expect(
      nslookupResolved("Server: 223.5.5.5\n** server can't find x: NXDOMAIN"),
      isFalse,
    );
    expect(nslookupResolved(''), isFalse);
  });
}
