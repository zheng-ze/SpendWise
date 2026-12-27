import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/provider_not_bound.dart';

final entryCommandsProvider = Provider<EntryCommands>(
  (ref) => throw const ProviderNotBound('entryCommandsProvider'),
);

final accountCommandsProvider = Provider<AccountCommands>(
  (ref) => throw const ProviderNotBound('accountCommandsProvider'),
);

final categoryCommandsProvider = Provider<CategoryCommands>(
  (ref) => throw const ProviderNotBound('categoryCommandsProvider'),
);

final planCommandsProvider = Provider<PlanCommands>(
  (ref) => throw const ProviderNotBound('planCommandsProvider'),
);

final budgetCommandsProvider = Provider<BudgetCommands>(
  (ref) => throw const ProviderNotBound('budgetCommandsProvider'),
);
