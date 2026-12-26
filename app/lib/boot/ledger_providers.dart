import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/ledger_reads.dart';
import 'package:spendwise/boot/provider_not_bound.dart';

final ledgerReadsProvider = Provider<LedgerReads?>(
  (ref) => throw const ProviderNotBound('ledgerReadsProvider'),
);
