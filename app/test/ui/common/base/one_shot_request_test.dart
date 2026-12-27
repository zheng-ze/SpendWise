import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/base/one_shot_request.dart';

final _requestProvider =
    NotifierProvider<OneShotRequestNotifier, OneShotRequest?>(
      OneShotRequestNotifier.new,
    );

ProviderContainer _newContainer() {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  return container;
}

OneShotRequest _pending(ProviderContainer container) {
  final request = container.read(_requestProvider);
  if (request == null) throw StateError('expected a pending request');
  return request;
}

void main() {
  test('starts with no pending request', () {
    expect(_newContainer().read(_requestProvider), isNull);
  });

  test('two requests leave only the latest pending', () {
    final container = _newContainer();
    final notifier = container.read(_requestProvider.notifier)..request();
    final first = _pending(container);
    notifier.request();
    final second = _pending(container);

    expect(second.occurrence, greaterThan(first.occurrence));
    expect(second, isNot(equals(first)));
  });

  test('consume clears the pending request when it matches', () {
    final container = _newContainer();
    container.read(_requestProvider.notifier)
      ..request()
      ..consume(_pending(container));

    expect(container.read(_requestProvider), isNull);
  });

  test('consume of a stale request leaves the replacement pending', () {
    final container = _newContainer();
    final notifier = container.read(_requestProvider.notifier)..request();
    final stale = _pending(container);
    notifier.request();
    final replacement = _pending(container);

    notifier.consume(stale);

    expect(container.read(_requestProvider), replacement);
  });

  test('requests do not leak between containers', () {
    final first = _newContainer();
    final second = _newContainer();

    first.read(_requestProvider.notifier).request();

    expect(first.read(_requestProvider), isNotNull);
    expect(second.read(_requestProvider), isNull);
  });
}
