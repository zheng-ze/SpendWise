import 'package:domain/domain.dart';
import 'package:test_support/src/test_ids.dart';

const accountIdBase = 100;
const pocketIdBase = 200;
const categoryIdBase = 300;
const entryIdBase = 400;
const planIdBase = 500;
const _unknownId = 999;

final DateTime ledgerPropertyEpoch = DateTime.utc(2026);

const _unknownRate = 12;
const _poolSize = 12;
const _dayRange = 120;

class LedgerPicks {
  LedgerPicks(this._values);

  final List<int> _values;

  var _next = 0;

  int number(int bound) {
    final value = _values[_next % _values.length];
    final salt = _next ~/ _values.length;
    _next++;
    return (value + salt * 37) % bound;
  }

  bool chance(int percent) => number(100) < percent;

  T of<T>(List<T> options) => options[number(options.length)];

  String poolId(int base) => testId(base + number(_poolSize));

  String existingId(Iterable<String> ids) {
    final known = ids.toList();
    if (known.isEmpty || chance(_unknownRate)) return testId(_unknownId);
    return of(known);
  }

  String? optionalId(Iterable<String> ids) =>
      chance(40) ? null : existingId(ids);

  DateTime date() => addDays(ledgerPropertyEpoch, number(_dayRange));

  Decimal amount() {
    if (chance(5)) return Decimal.zero;
    final cents = number(100) * 137 + 1;
    final sign = chance(60) ? -1 : 1;
    return Decimal.fromInt(sign * cents).shift(-2);
  }

  LifecycleState lifecycle() =>
      chance(85) ? LifecycleState.active : of(LifecycleState.values);
}
