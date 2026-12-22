import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/persistence/store/persistence_processor.dart';

sealed class AppPhase {
  const new();
}

class Loading extends AppPhase {
  const new();
}

class Ready extends AppPhase {
  const new({required this.ledger, required this.persistence});

  final Ledger ledger;

  final PersistenceProcessor persistence;
}

class Failed extends AppPhase {
  const new(this.error, [this.stackTrace]);

  final Object error;

  final StackTrace? stackTrace;
}
