import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';

import '../../../support/step_recorder.dart';

import '../../../support/ui_test_timeout.dart';

class _Emitter extends Notifier<int> with StepEmitter<String> {
  @override
  int build() => 0;
}

final _plainProvider = NotifierProvider<_Emitter, int>(_Emitter.new);
final NotifierProvider<_Emitter, int> _autoProvider =
    NotifierProvider.autoDispose<_Emitter, int>(_Emitter.new);

void main() {
  group('StepChannel', () {
    test('delivers a step synchronously to every attached listener', () {
      final channel = StepChannel<String>();
      final first = <String>[];
      final second = <String>[];
      channel.listen(first.add);
      channel.listen(second.add);

      channel.emit('a');

      expect(first, ['a']);
      expect(second, ['a']);
    });

    test('drops a step emitted with no listener and never replays it', () {
      final channel = StepChannel<String>();
      channel.emit('lost');
      final received = <String>[];

      channel.listen(received.add);

      expect(received, isEmpty);
    });

    test('closing a subscription twice runs its cleanup once', () {
      var closed = 0;
      final subscription = StepSubscription(() => closed++);

      subscription
        ..close()
        ..close();

      expect(closed, 1);
    });

    test('closing a listener stops its delivery only', () {
      final channel = StepChannel<String>();
      final closed = <String>[];
      final open = <String>[];
      final close = channel.listen(closed.add);
      channel.listen(open.add);

      close.close();
      channel.emit('a');

      expect(closed, isEmpty);
      expect(open, ['a']);
    });

    test('a listener ignoring a step causes no repeat delivery', () {
      final channel = StepChannel<String>();
      var calls = 0;
      channel.listen((_) => calls++);

      channel.emit('a');

      expect(calls, 1);
    });
  });

  group('StepEmitter', () {
    test('emitStep reaches the channel while the notifier is mounted', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(_plainProvider.notifier);
      final recorder = StepRecorder<String>(notifier);

      notifier.emitStep('a');

      expect(recorder.single, 'a');
    });

    test('emitStep after the notifier is disposed is a no-op', () {
      final container = ProviderContainer();
      final notifier = container.read(_plainProvider.notifier);
      final recorder = StepRecorder<String>(notifier);
      container.dispose();

      notifier.emitStep('a');

      expect(recorder.steps, isEmpty);
    });

    test('the channel survives a rebuild of the notifier', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(_plainProvider.notifier);
      final recorder = StepRecorder<String>(notifier);

      container.invalidate(_plainProvider);
      container.read(_plainProvider);
      notifier.emitStep('a');

      expect(recorder.single, 'a');
    });
  });

  group('listenToSteps', () {
    testWidgets('delivers steps and keeps an autoDispose provider alive', (
      tester,
    ) async {
      final received = <String>[];
      late StepSubscription close;
      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          child: Consumer(
            builder: (context, ref, child) {
              container = ProviderScope.containerOf(context);
              return const SizedBox();
            },
          ),
        ),
      );
      final element = tester.element(find.byType(Consumer));
      final ref = element as WidgetRef;
      close = listenToSteps<String>(ref, _autoProvider.notifier, received.add);
      final first = container.read(_autoProvider.notifier);
      await tester.pump();
      await tester.pump();

      expect(container.read(_autoProvider.notifier), same(first));
      first.emitStep('a');
      close.close();
      await tester.pump();
      container.read(_autoProvider.notifier).emitStep('b');

      expect(received, ['a']);
    }, timeout: uiTestTimeout);
  });
}
