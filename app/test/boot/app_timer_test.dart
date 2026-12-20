import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_timer.dart';

const _delay = Duration(seconds: 5);

void main() {
  test('the real timer fires once after its delay', () {
    fakeAsync((async) {
      var fired = 0;
      armRealTimer(_delay, () => fired += 1);

      async.elapse(_delay - const Duration(seconds: 1));
      expect(fired, 0);

      async.elapse(const Duration(seconds: 1));
      expect(fired, 1);
    });
  });

  test('a cancelled timer never fires', () {
    fakeAsync((async) {
      var fired = 0;
      armRealTimer(_delay, () => fired += 1).cancel();

      async.elapse(_delay * 2);

      expect(fired, 0);
    });
  });
}
