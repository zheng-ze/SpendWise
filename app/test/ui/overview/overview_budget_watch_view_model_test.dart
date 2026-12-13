import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/seed_data.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';

import '../../ledger/analysis_pace_fixture.dart';
import '../../support/forecast_read_queries.dart';
import 'overview_fixture.dart';

final _unscopedLimit = Decimal.fromInt(1200);

const _diningOverChip = 'Over by S\$98.15';
const _transportOverChip = 'Over by S\$11.07';
const _onPaceChip = 'On pace';

Ledger _paceLedger({bool unscoped = true}) {
  final ledger = Ledger();
  addPaceHistory(ledger);
  ledger.commands.addBudget(paceCategoryIDs[paceDining], paceDiningLimit);
  ledger.commands.addBudget(paceCategoryIDs[paceGroceries], paceGroceriesLimit);
  ledger.commands.addBudget(paceCategoryIDs[paceTransport], paceTransportLimit);
  if (unscoped) ledger.commands.addBudget(null, _unscopedLimit);
  return ledger;
}

Ledger _seedLedger() {
  final state = LedgerState();
  buildSeed(state, today: fixtureToday);
  final dining = state.categories.values.firstWhere((c) => c.name == 'Dining');
  state.addBudget(dining.id, Decimal.fromInt(350));
  return Ledger(state: state);
}

Future<OverviewViewState> _settled(Ledger ledger) async {
  final container = overviewContainer(ledger, clock: () => paceToday);
  container.listen(overviewViewModelProvider, (_, _) {});
  await settleAnalysis(container, ledger);
  return container.read(overviewViewModelProvider).requireValue;
}

Future<OverviewViewState> _settledWithForecastRead(
  ForecastReadTransform transform,
) {
  final ledger = _paceLedger();
  final container = overviewContainer(
    ledger,
    clock: () => paceToday,
    extraOverrides: [forecastReadOverride(transform)],
  );
  container.listen(overviewViewModelProvider, (_, _) {});
  return settleAnalysis(
    container,
    ledger,
  ).then((_) => container.read(overviewViewModelProvider).requireValue);
}

void main() {
  group('Budget watch forecasts', () {
    test('rows carry the forecast chips and the headline counts the unscoped budget', () async {
      final viewState = await _settled(_paceLedger());

      final chips = {
        for (final card in viewState.budgetWatch.valueOrNull!.cards)
          card.name: card.forecast?.chip,
      };
      expect(chips, {
        paceDining: _diningOverChip,
        paceGroceries: _onPaceChip,
        paceTransport: _transportOverChip,
      });
      expect(
        viewState.budgetWatch.valueOrNull?.headline,
        contains('2 budgets'),
      );
    });

    test('without an unscoped budget the derived cap counts as over', () async {
      final viewState = await _settled(_paceLedger(unscoped: false));

      expect(
        viewState.budgetWatch.valueOrNull?.headline,
        contains('3 budgets'),
      );
    });

    test('without a baseline rows keep the allowance only', () async {
      final viewState = await _settled(_seedLedger());

      final row = viewState.budgetWatch.valueOrNull!.cards.single;
      expect(row.allowance, isNotNull);
      expect(row.forecast, isNull);
      expect(viewState.budgetWatch.valueOrNull?.headline, isNull);
    });

    test('stays pending while both analysis reads are blocked', () async {
      final ledger = _paceLedger();
      final pending = Completer<List<AnalysisItem>>();
      final container = overviewContainer(
        ledger,
        clock: () => paceToday,
        runner: (_) => pending.future,
      );
      container.listen(overviewViewModelProvider, (_, _) {});
      await pumpEventQueue();

      final viewState = container.read(overviewViewModelProvider).requireValue;

      expect(viewState.budgetWatch, isSectionLoading);
      expect(viewState.budgetWatch.valueOrNull?.headline, isNull);
      expect(viewState.budgetWatch, isNot(isSectionFailed));
    });

    test(
      'flags Budget watch as failed when both analysis reads fail',
      () async {
        final ledger = _paceLedger();
        final container = overviewContainer(
          ledger,
          clock: () => paceToday,
          runner: (_) => Future.error(StateError('boom')),
        );
        container.listen(overviewViewModelProvider, (_, _) {});
        await pumpEventQueue();

        final viewState = container
            .read(overviewViewModelProvider)
            .requireValue;

        expect(viewState.budgetWatch, isSectionFailed);
        expect(viewState.budgetWatch.valueOrNull?.headline, isNull);
      },
    );

    test('stays pending while only the forecast read is pending', () async {
      final viewState = await _settledWithForecastRead(
        (_) => forecastReadPending,
      );

      expect(viewState.budgetWatch, isSectionLoading);
      expect(viewState.budgetWatch.valueOrNull?.headline, isNull);
      expect(viewState.budgetWatch, isNot(isSectionFailed));
    });

    test('ignores a forecast read from an older ledger revision', () async {
      final viewState = await _settledWithForecastRead(
        (real) => forecastReadStamped(real, real.sourceRevision! - 1),
      );

      expect(viewState.budgetWatch, isSectionLoading);
      expect(viewState.budgetWatch.valueOrNull?.headline, isNull);
      expect(viewState.budgetWatch, isNot(isSectionFailed));
    });

    test(
      'flags Budget watch as failed when only the forecast read fails',
      () async {
        final viewState = await _settledWithForecastRead(
          (_) => forecastReadFailed(StateError('boom')),
        );

        expect(viewState.budgetWatch, isSectionFailed);
        expect(viewState.budgetWatch.valueOrNull?.headline, isNull);
      },
    );
  });
}
