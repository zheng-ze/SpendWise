import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show Listenable;

abstract interface class LedgerReads implements Listenable {
  LedgerView get state;

  int get revision;

  List<TransactionCategory> categories(CategoryKind kind);
}
