import 'package:flutter_test/flutter_test.dart';

const _maxAttempts = 2000;

Future<void> pumpUntil(bool Function() done, {required String reason}) async {
  for (var attempt = 0; attempt < _maxAttempts; attempt++) {
    if (done()) return;
    await pumpEventQueue(times: 1);
  }
  expect(done(), isTrue, reason: reason);
}
