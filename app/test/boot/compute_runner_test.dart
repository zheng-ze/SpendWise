import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/compute_runner.dart';

int _double(int value) => value * 2;

void main() {
  test('runInline returns the task result', () async {
    expect(await runInline(() => _double(21)), 42);
  });

  test('runInline surfaces a task failure', () async {
    await expectLater(
      runInline<int>(() => throw StateError('boom')),
      throwsStateError,
    );
  });

  test('runInIsolate returns the task result', () async {
    const value = 21;

    expect(await runInIsolate(() => _double(value)), 42);
  });

  test('runInIsolate surfaces a task failure', () async {
    await expectLater(
      runInIsolate<int>(() => throw StateError('boom')),
      throwsStateError,
    );
  });
}
