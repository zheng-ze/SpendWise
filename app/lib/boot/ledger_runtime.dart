import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:spendwise/boot/command_providers.dart';
import 'package:spendwise/boot/ledger_not_ready.dart';
import 'package:spendwise/boot/ledger_providers.dart';
import 'package:spendwise/boot/provider_not_bound.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ledger/ledger_commands.dart';

final ledgerProvider = Provider<Ledger?>(
  (ref) => throw const ProviderNotBound('ledgerProvider'),
);

final _ledgerCommandsProvider = Provider<LedgerCommands>((ref) {
  final ledger = ref.watch(ledgerProvider);
  if (ledger == null) {
    throw const LedgerNotReady('Ledger commands require a ready ledger.');
  }
  return ledger.commands;
});

List<Override> get ledgerBindings => [
  ledgerReadsProvider.overrideWith((ref) => ref.watch(ledgerProvider)),
  entryCommandsProvider.overrideWith(
    (ref) => ref.watch(_ledgerCommandsProvider),
  ),
  accountCommandsProvider.overrideWith(
    (ref) => ref.watch(_ledgerCommandsProvider),
  ),
  categoryCommandsProvider.overrideWith(
    (ref) => ref.watch(_ledgerCommandsProvider),
  ),
  planCommandsProvider.overrideWith(
    (ref) => ref.watch(_ledgerCommandsProvider),
  ),
  budgetCommandsProvider.overrideWith(
    (ref) => ref.watch(_ledgerCommandsProvider),
  ),
];
