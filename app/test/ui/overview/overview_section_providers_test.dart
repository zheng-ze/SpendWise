import 'dart:async';

import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/overview/overview_safe_to_spend_mapping.dart';
import 'package:spendwise/ui/overview/overview_section_providers.dart';

import '../../ledger/analysis_test_support.dart';
import 'overview_fixture.dart';

class _FailingRunner {
  bool failing = true;

  Future<List<AnalysisItem>> call(LedgerView state) =>
      failing ? Future.error(StateError('boom')) : syncComputeRunner(state);
}

void main() {
  setUp(() {
    silenceDebugPrint();
    SharedPreferences.setMockInitialValues({});
  });

  group('one section through its own provider', () {
    test('Today is ready with the figures of the ledger', () async {
      final ledger = Ledger(state: defaultState());
      final container = overviewContainer(ledger);
      container.listen(overviewTodayProvider, (_, _) {});
      await settleAnalysis(container, ledger);

      final today = container.read(overviewTodayProvider);

      expect(today.valueOrNull?.spent, Decimal.parse('45.70'));
    });

    test('Safe to spend without a spendable account needs no read', () async {
      final state = LedgerState();
      final ledger = Ledger(state: state);
      final container = overviewContainer(ledger);

      final section = container.read(overviewSafeToSpendProvider);

      expect(
        section,
        const SectionReady<OverviewSafeToSpend>(OverviewSafeToSpendNoAccount()),
      );
    });
  });

  group('failed reads', () {
    test('Today fails with its read and recovers on retry', () async {
      final ledger = Ledger(state: defaultState());
      final runner = _FailingRunner();
      final container = overviewContainer(ledger, runner: runner.call);
      container.listen(overviewTodayProvider, (_, _) {});
      await pumpEventQueue();
      expect(container.read(overviewTodayProvider), isSectionFailed);

      runner.failing = false;
      unawaited(container.read(analysisQueriesProvider)?.retry());
      await settleAnalysis(container, ledger);

      expect(container.read(overviewTodayProvider), isSectionReady);
    });
  });

  group('recompute isolation', () {
    test('a read settling leaves ledger-only sections alone', () async {
      final ledger = Ledger(state: defaultState());
      final runner = _FailingRunner();
      final container = overviewContainer(ledger, runner: runner.call);
      var balanceRebuilds = 0;
      var attentionRebuilds = 0;
      var todayRebuilds = 0;
      container.listen(overviewAccountBalancesProvider, (_, _) {
        balanceRebuilds++;
      });
      container.listen(
        overviewAttentionProvider,
        (_, _) => attentionRebuilds++,
      );
      container.listen(overviewTodayProvider, (_, _) => todayRebuilds++);
      await pumpEventQueue();

      runner.failing = false;
      unawaited(container.read(analysisQueriesProvider)?.retry());
      await settleAnalysis(container, ledger);

      expect(todayRebuilds, greaterThan(0));
      expect(balanceRebuilds, 0);
      expect(attentionRebuilds, 0);
    });
  });
}
