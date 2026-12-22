import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/import/xlsx/xlsx_sheet.dart';

void main() {
  test('a read failure describes itself with its message', () {
    const failure = XlsxReadFailure('broken sheet');

    expect('$failure', 'XlsxReadFailure: broken sheet');
  });
}
