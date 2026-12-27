import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/display_preferences_providers.dart';
import 'package:spendwise/settings/chosen_source_ids.dart';
import 'package:spendwise/settings/display_preferences.dart';

final chosenAccountIDsProvider = Provider<Set<String>>(
  (ref) => ref
      .watch(
        displayPreferencesProvider.select((value) => value.accountBalanceIDs),
      )
      .ids,
);

final savingsPocketIDProvider = Provider<String?>(
  (ref) => ref.watch(
    displayPreferencesProvider.select((value) => value.savingsPocketID),
  ),
);

class OverviewPreferences {
  const new(this._ref);

  final Ref _ref;

  Future<void> setChosenAccounts(Set<String> ids) => _update(
    (current) => current.copyWith(accountBalanceIDs: ChosenSourceIDs(ids)),
  );

  Future<void> setSavingsPocket(String id) =>
      _update((current) => current.copyWith(savingsPocketID: () => id));

  Future<void> _update(
    DisplayPreferences Function(DisplayPreferences current) change,
  ) {
    final next = change(_ref.read(displayPreferencesProvider));
    return _ref.read(displayPreferencesProvider.notifier).replace(next);
  }
}

final overviewPreferencesProvider = Provider<OverviewPreferences>(
  OverviewPreferences.new,
);
