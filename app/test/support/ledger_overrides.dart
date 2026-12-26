import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:spendwise/boot/analysis_providers.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/ledger_runtime.dart';
import 'package:spendwise/ledger/ledger.dart';

List<Override> ledgerOverrides(Ledger? ledger) =>
    ledgerOverridesFrom(ledgerProvider.overrideWithValue(ledger));

List<Override> ledgerOverridesFrom(Override ledgerOverride) => [
  ledgerOverride,
  ...ledgerBindings,
];

List<Override> analysisOverrides({
  AnalysisReadsNotifier Function() notifier = AnalysisQueriesNotifier.new,
}) => [analysisQueriesProvider.overrideWith(notifier)];
