import 'package:analysis/analysis_failure.dart';
import 'package:test/test.dart';

void main() {
  test('invalid input names the parameter, value and reason', () {
    const failure = InvalidAnalysisInput(-1, 'limit', 'Limit is negative.');

    expect(failure.toString(), contains('limit'));
    expect(failure.toString(), contains('-1'));
    expect(failure.toString(), contains('Limit is negative.'));
  });

  test('an inconsistent ledger carries its message', () {
    const failure = InconsistentLedger('Holder has no owning account.');

    expect(failure.toString(), contains('Holder has no owning account.'));
  });
}
