import 'package:test/test.dart';

import '../lcov.dart';

void main() {
  group('parseLcov', () {
    test('keys a source by its path from lib', () {
      final report = parseLcov([
        'SF:/repo/packages/domain/lib/src/a.dart',
        'DA:3,1',
        'SF:lib/b.dart',
        'DA:4,0',
      ]);

      expect(report.keys, ['lib/src/a.dart', 'lib/b.dart']);
    });

    test('reads line and branch records and ignores totals', () {
      final report = parseLcov([
        'SF:lib/a.dart',
        'DA:3,2',
        'LF:1',
        'BRDA:3,0,0,5',
        'BRDA:7,0,1,-',
        'BRF:2',
        'end_of_record',
      ]);

      final source = report['lib/a.dart'];
      expect(source?.lines, [(line: 3, hits: 2)]);
      expect(source?.branches, [(line: 3, hits: 5), (line: 7, hits: 0)]);
    });

    test('keeps the highest hits when reports are merged', () {
      const shard = ['SF:lib/a.dart', 'DA:3,0', 'BRDA:3,0,0,-'];
      final report = parseLcov([
        ...shard,
        'SF:lib/a.dart',
        'DA:3,4',
        'BRDA:3,0,0,2',
        ...shard,
      ]);

      final source = report['lib/a.dart'];
      expect(source?.lines, [(line: 3, hits: 4)]);
      expect(source?.branches, [(line: 3, hits: 2)]);
    });

    test('counts two branches on one line separately', () {
      final report = parseLcov([
        'SF:lib/a.dart',
        'BRDA:3,0,0,1',
        'BRDA:3,0,1,0',
      ]);

      expect(report['lib/a.dart']?.branches, hasLength(2));
    });
  });
}
