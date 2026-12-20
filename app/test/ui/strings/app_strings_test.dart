import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/strings/app_strings.dart';

void main() {
  test('deleteTitle names the item being deleted', () {
    expect(deleteTitle('Lunch'), 'Delete Lunch?');
  });

  test('nextPlanSentence joins name, date and amount', () {
    final sentence = nextPlanSentence(
      name: 'Rent',
      date: '1 Jan',
      amount: 'S\$1.00',
    );

    expect(sentence, 'Next plan: Rent on 1 Jan, S\$1.00.');
  });
}
