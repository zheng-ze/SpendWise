import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/display_preferences_providers.dart';

// MARK: - Reads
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

// MARK: - Writes
class OverviewPreferences {
  const OverviewPreferences(this._ref);

  final Ref _ref;

  Future<void> setChosenAccounts(Set<String> ids) {
    final current = _ref.read(displayPreferencesProvider);
    final next = current.copyWith(accountBalanceIDs: ChosenSourceIDs(ids));
    return _ref.read(displayPreferencesProvider.notifier).replace(next);
  }

  Future<void> setSavingsPocket(String id) {
    final current = _ref.read(displayPreferencesProvider);
    final next = current.copyWith(savingsPocketID: () => id);
    return _ref.read(displayPreferencesProvider.notifier).replace(next);
  }
}

final overviewPreferencesProvider = Provider<OverviewPreferences>(
  OverviewPreferences.new,
);
