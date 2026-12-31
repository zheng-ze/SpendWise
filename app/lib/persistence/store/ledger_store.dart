import 'package:domain/domain.dart';
import 'package:spendwise/boot/save_banner_state.dart';

abstract class LedgerStore {
  Future<LedgerState> load();

  Future<void> seedIfFirstLaunch(List<LedgerChange> changes);

  Future<void> start();

  void enqueue(List<LedgerChange> changes);

  Future<void> flushNow();

  Future<void> setErrorHandler(SaveErrorHandler handler);

  void dispose();
}
