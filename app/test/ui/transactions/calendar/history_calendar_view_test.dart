import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/transactions/calendar/history_calendar_view.dart';

void main() {
  test('nextPlanSentence joins name, date and amount', () {
    final sentence = nextPlanSentence(
      name: 'Rent',
      date: '1 Jan',
      amount: r'S$1.00',
    );

    expect(sentence, r'Next plan: Rent on 1 Jan, S$1.00.');
  });
}
