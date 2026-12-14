import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/settings/category/category_list_view_model.dart';

import '../../../support/step_recorder.dart';

void main() {
  final food = TransactionCategory(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Food',
    kind: CategoryKind.expense,
    colorHex: '#FF0000',
    includeInAnalysis: true,
    parentID: null,
    symbol: 'restaurant',
  );
  final snacks = TransactionCategory(
    id: 'a0000000-0000-0000-0000-000000000002',
    name: 'Snacks',
    kind: CategoryKind.expense,
    colorHex: '#FF0000',
    includeInAnalysis: true,
    parentID: food.id,
    symbol: 'cake',
  );
  final salary = TransactionCategory(
    id: 'a0000000-0000-0000-0000-000000000003',
    name: 'Salary',
    kind: CategoryKind.income,
    colorHex: '#0000FF',
    includeInAnalysis: true,
    parentID: null,
    symbol: 'payments',
  );

  Ledger buildLedger(List<TransactionCategory> categories) {
    return Ledger(
      state: LedgerState(categories: {for (final c in categories) c.id: c}),
    );
  }

  ProviderContainer buildContainer(Ledger ledger) {
    final container = ProviderContainer(
      overrides: [ledgerProvider.overrideWithValue(ledger)],
    );
    addTearDown(container.dispose);
    container.listen(categoryListViewModelProvider, (previous, next) {});
    return container;
  }

  test('requestNewCategory emits a bare CategoryFormRequested', () {
    final container = buildContainer(buildLedger([]));
    final viewModel = container.read(categoryListViewModelProvider.notifier);
    final recorder = StepRecorder<CategoryListStep>(viewModel);
    addTearDown(recorder.close);

    viewModel.requestNewCategory();

    final requested = recorder.single as CategoryFormRequested;
    expect(requested.category, isNull);
    expect(requested.presetParentID, isNull);
  });

  test('requestEditCategory emits CategoryFormRequested for that category', () {
    final container = buildContainer(buildLedger([food]));
    final viewModel = container.read(categoryListViewModelProvider.notifier);
    final recorder = StepRecorder<CategoryListStep>(viewModel);
    addTearDown(recorder.close);

    viewModel.requestEditCategory(food);

    final requested = recorder.single as CategoryFormRequested;
    expect(requested.category, food);
    expect(requested.presetParentID, isNull);
  });

  test(
    'requestNewSubcategory emits CategoryFormRequested preset to the parent',
    () {
      final container = buildContainer(buildLedger([food]));
      final viewModel = container.read(categoryListViewModelProvider.notifier);
      final recorder = StepRecorder<CategoryListStep>(viewModel);
      addTearDown(recorder.close);

      viewModel.requestNewSubcategory(food);

      final requested = recorder.single as CategoryFormRequested;
      expect(requested.category, isNull);
      expect(requested.presetParentID, food.id);
    },
  );

  test('deleteCategory archives the category and needs no step', () async {
    final ledger = buildLedger([food]);
    final container = buildContainer(ledger);
    final viewModel = container.read(categoryListViewModelProvider.notifier);
    final recorder = StepRecorder<CategoryListStep>(viewModel);
    addTearDown(recorder.close);

    await viewModel.deleteCategory(food.id);

    expect(
      ledger.state.categories[food.id]!.lifecycle,
      LifecycleState.archived,
    );
    expect(recorder.steps, isEmpty);
  });

  test('groups categories into income and expense lists', () {
    final container = buildContainer(buildLedger([food, snacks, salary]));

    final state = container.read(categoryListViewModelProvider).value;

    expect(state?.income.map((c) => c.id), [salary.id]);
    expect(state?.expense.map((c) => c.id), [food.id, snacks.id]);
  });

  test('a ledger change refreshes the income and expense lists', () {
    final ledger = buildLedger([food, snacks, salary]);
    final container = buildContainer(ledger);

    ledger.commands.deleteCategory(snacks.id);

    final state = container.read(categoryListViewModelProvider).value;
    expect(state?.expense.map((c) => c.id), [food.id]);
  });

  test('an unmounted view model stops listening to the ledger', () async {
    final ledger = ListenerTrackingLedger(
      LedgerState(categories: {food.id: food}),
    );
    final container = ProviderContainer(
      overrides: [ledgerProvider.overrideWithValue(ledger)],
    );
    addTearDown(container.dispose);
    final mounted = container.listen(categoryListViewModelProvider, (_, _) {});
    expect(ledger.isListened, isTrue);

    mounted.close();
    await container.pump();

    expect(ledger.isListened, isFalse);
  });

  test('a ledger change refreshes the lists and emits no step', () {
    final ledger = buildLedger([food]);
    final container = buildContainer(ledger);
    final viewModel = container.read(categoryListViewModelProvider.notifier);
    final recorder = StepRecorder<CategoryListStep>(viewModel);
    addTearDown(recorder.close);

    ledger.commands.deleteCategory(food.id);

    final state = container.read(categoryListViewModelProvider).value;
    expect(state?.expense, isEmpty);
    expect(recorder.steps, isEmpty);
  });

  test('emitting with no listener is ignored and a later one gets nothing', () {
    final container = buildContainer(buildLedger([]));
    final viewModel = container.read(categoryListViewModelProvider.notifier);

    expect(viewModel.requestNewCategory, returnsNormally);

    final recorder = StepRecorder<CategoryListStep>(viewModel);
    addTearDown(recorder.close);
    expect(recorder.steps, isEmpty);
  });
}

class ListenerTrackingLedger extends Ledger {
  ListenerTrackingLedger(LedgerState state) : super(state: state);

  bool get isListened => hasListeners;
}
