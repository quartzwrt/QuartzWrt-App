import 'package:flutter_test/flutter_test.dart';
import 'package:quartzwrt_app/api/models.dart';
import 'package:quartzwrt_app/features/cellular/lock_safety.dart';
import 'package:quartzwrt_app/features/cellular/qmodem_client.dart';

QmodemReadResult _ok(Map<String, dynamic> data) =>
    QmodemReadResult(true, data: data);

void main() {
  test('parseLockband parses available + locked bands', () {
    final r = _ok({
      'lockband': {
        'UMTS': {
          'available_band': [
            {'band_id': '1', 'band_name': 'UMTS_1'},
          ],
          'lock_band': [],
        },
        'LTE': {
          'available_band': [
            {'band_id': '1', 'band_name': 'LTE_B1'},
            {'band_id': '3', 'band_name': 'LTE_B3'},
          ],
          'lock_band': ['3'],
        },
        'NR': {
          'available_band': [
            {'band_id': '78', 'band_name': 'NR_N78'},
            {'band_id': '41', 'band_name': 'NR_N41'},
          ],
          'lock_band': ['78'],
        },
      },
    });
    final m = parseLockband(r);
    expect(m['NR']!.available.map((e) => e.name), ['NR_N78', 'NR_N41']);
    expect(m['NR']!.locked, ['78']);
    expect(m['LTE']!.isLocked, isTrue);
    expect(m['UMTS']!.isLocked, isFalse);
    expect(bandLockMatches(m['NR'], ['78']), isTrue);
    // 上游把「全部频段」当作未锁定：归一为空
    final all = parseLockband(
      _ok({
        'lockband': {
          'NR': {
            'available_band': [
              {'band_id': '78', 'band_name': 'NR_N78'},
              {'band_id': '41', 'band_name': 'NR_N41'},
            ],
            'lock_band': ['41', '78'],
          },
        },
      }),
    );
    expect(all['NR']!.locked, isEmpty);
    expect(all['NR']!.isLocked, isFalse);
    expect(bandLockMatches(m['NR'], ['78', '41']), isFalse);
    expect(
      bandLockParamsJson('NR', ['78', '41']),
      '{"band_class":"NR","lock_band":"41,78"}',
    );
    expect(bandLockParamsJson('NR', []), '{"band_class":"NR","lock_band":""}');
  });

  test('parseCellLock handles locked and unlocked shapes', () {
    final unlocked = parseCellLock(
      _ok({
        'neighborcell': {
          'NR': [],
          'LTE': [],
          'lockcell_status': {'Status': 'unlock'},
          'lockcell_boot_hook': {
            'enabled': false,
            'delay': '15',
            'at_cmds': [],
          },
        },
      }),
    );
    expect(unlocked.locked, isFalse);
    expect(unlocked.bootHookEnabled, isFalse);

    final locked = parseCellLock(
      _ok({
        'neighborcell': {
          'lockcell_status': {
            'Status': 'lock',
            'Rat': 'NR',
            'Lock Type': 'pci',
            'ARFCN': '620640',
            'PCI': '900',
            'SCS': '3',
            'NR BAND': '78',
          },
          'lockcell_boot_hook': {'enabled': true},
        },
      }),
    );
    expect(locked.locked, isTrue);
    expect(locked.rat, 'NR');
    expect(locked.arfcn, '620640');
    expect(locked.pci, '900');
    expect(locked.band, '78');
    expect(locked.bootHookEnabled, isTrue);
  });

  test('cell lock matching and rollback params', () {
    const req = CellLockRequest(
      rat: '1',
      pci: '900',
      arfcn: '620640',
      band: '78',
      scs: '1',
    );
    expect(
      cellLockApplyError(
        _ok({
          'result': {'setlockcell': 'OK'},
        }),
        isUnlock: false,
      ),
      isNull,
    );
    expect(
      cellLockApplyError(
        _ok({
          'result': {'setlockcell': 'ERROR: unsupported'},
        }),
        isUnlock: false,
      ),
      contains('ERROR'),
    );
    expect(
      cellLockMatches(
        const CellLockState(
          locked: true,
          rat: 'NR',
          arfcn: '620640',
          pci: '900',
        ),
        req,
      ),
      isTrue,
    );
    expect(
      cellLockMatches(
        const CellLockState(
          locked: false,
          rat: 'NR',
          arfcn: '620640',
          pci: '900',
        ),
        req,
      ),
      isFalse,
    );
    expect(
      cellLockMatches(
        const CellLockState(
          locked: true,
          rat: 'LTE',
          arfcn: '620640',
          pci: '900',
        ),
        req,
      ),
      isFalse,
    );

    final rollback = cellLockRollbackJson(
      const CellLockState(
        locked: true,
        rat: 'NR',
        arfcn: '620640',
        pci: '900',
        band: '78',
        scs: '3',
      ),
    );
    expect(rollback, contains('"rat":"1"'));
    expect(rollback, contains('"arfcn":"620640"'));
    expect(cellLockRollbackJson(const CellLockState()), contains('"pci":""'));
  });

  test('cellularHealthy checks registration and dial state', () {
    final snap = Snapshot({
      'v': 1,
      'cellular': {
        'available': true,
        'modems': [
          {
            'id': '8_1',
            'registered': true,
            'connect_status': 'Yes',
            'dial': {'running': true},
          },
        ],
      },
    });
    expect(cellularHealthy(snap, '8_1'), isTrue);
    expect(cellularHealthy(snap, 'other'), isFalse);
    final drop = Snapshot({
      'v': 1,
      'cellular': {
        'available': true,
        'modems': [
          {
            'id': '8_1',
            'registered': true,
            'connect_status': 'Yes',
            'dial': {'running': false},
          },
        ],
      },
    });
    expect(cellularHealthy(drop, '8_1'), isFalse);
    expect(cellularHealthy(null, '8_1'), isFalse);
  });
}
