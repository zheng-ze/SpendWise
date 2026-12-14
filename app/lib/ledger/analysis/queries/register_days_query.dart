import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/scope.dart';
import 'package:spendwise/ledger/analysis/summaries/register.dart';

class RegisterDaysQuery extends LedgerQuery<List<RegisterDay>> {
  RegisterDaysQuery({
    required DateRange window,
    Set<String>? sourceIDs,
    this.kind,
  }) : window = canonicalWindow(window),
       sourceIDs = normalizedScope(sourceIDs);

  final DateRange window;

  final Set<String>? sourceIDs;

  final EntryKind? kind;

  @override
  List<RegisterDay> evaluate(LedgerView ledger) {
    return registerDays(
      ledger: ledger,
      window: window,
      sourceIDs: sourceIDs,
      kind: kind,
    );
  }

  @override
  List<Object?> get props => [window, sourceIDs, kind];
}
