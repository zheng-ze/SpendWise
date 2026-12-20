import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_logger.dart';

void main() {
  test('the default logger accepts an error with its stack trace', () {
    expect(
      () => defaultAppLogger.error(
        'failed',
        error: StateError('boom'),
        stackTrace: StackTrace.current,
      ),
      returnsNormally,
    );
  });

  test('the provider yields the default logger until overridden', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(appLoggerProvider), same(defaultAppLogger));
  });
}
