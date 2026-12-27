import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/feedback/delete_confirmation.dart';

void main() {
  test('deleteTitle names the item being deleted', () {
    expect(deleteTitle('Lunch'), 'Delete Lunch?');
  });
}
