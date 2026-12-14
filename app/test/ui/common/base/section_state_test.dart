import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ui/common/base/section_state.dart';

const _revision = 3;

AnalysisQueryResult<int> _read(
  AnalysisQueryState state, {
  int? value,
  int? sourceRevision = _revision,
}) => AnalysisQueryResult(
  value: value,
  state: state,
  sourceRevision: sourceRevision,
);

AnalysisQueryResult<int> _ready(int value) =>
    _read(AnalysisQueryState.ready, value: value);

AnalysisQueryResult<int> _failed() => _read(AnalysisQueryState.failed);

AnalysisQueryResult<int> _loading() => _read(AnalysisQueryState.loading);

AnalysisQueryResult<int> _stale(int value) => _read(
  AnalysisQueryState.ready,
  value: value,
  sourceRevision: _revision - 1,
);

SectionState<String> _build(AnalysisQueryResult<int> read) =>
    sectionStateOf(read, _revision, (value) => 'v$value');

SectionState<String> _build2(
  AnalysisQueryResult<int> a,
  AnalysisQueryResult<int> b,
) => combine2(a, b, _revision, (a, b) => 'v$a$b');

void main() {
  group('readinessOf', () {
    test('every read ready and current is ready', () {
      final readiness = readinessOf([_ready(1), _ready(2)], _revision);

      expect(readiness, SectionReadiness.ready);
    });

    test('no reads is ready', () {
      expect(readinessOf(const [], _revision), SectionReadiness.ready);
    });

    test('a read still loading is loading', () {
      final readiness = readinessOf([_ready(1), _loading()], _revision);

      expect(readiness, SectionReadiness.loading);
    });

    test('a loading read with a current value is loading', () {
      final readiness = readinessOf([
        _read(AnalysisQueryState.loading, value: 7),
      ], _revision);

      expect(readiness, SectionReadiness.loading);
    });

    test('a read from an older revision is loading', () {
      final readiness = readinessOf([_ready(1), _stale(2)], _revision);

      expect(readiness, SectionReadiness.loading);
    });

    test('a failed read wins over loading and ready reads', () {
      final readiness = readinessOf([_loading(), _failed()], _revision);

      expect(readiness, SectionReadiness.failed);
    });
  });

  group('sectionStateOf', () {
    test('a ready read with a current value maps to Ready', () {
      final section = _build(_ready(7));

      expect(section, const SectionReady('v7'));
      expect(section.valueOrNull, 'v7');
    });

    test('a loading read maps to Loading', () {
      final section = _build(_loading());

      expect(section, isA<SectionLoading<String>>());
      expect(section.valueOrNull, isNull);
    });

    test('a value from an older revision maps to Loading', () {
      expect(_build(_stale(7)), isA<SectionLoading<String>>());
    });

    test('a failed read maps to Failed even with a current value', () {
      final section = _build(_read(AnalysisQueryState.failed, value: 7));

      expect(section, isA<SectionFailed<String>>());
      expect(section.valueOrNull, isNull);
    });

    test('the mapper is not called without a ready read', () {
      var calls = 0;
      sectionStateOf(_loading(), _revision, (value) {
        calls++;
        return value;
      });

      expect(calls, 0);
    });
  });

  group('combine2', () {
    test('maps both values when both reads are ready', () {
      expect(_build2(_ready(1), _ready(2)), const SectionReady('v12'));
    });

    test('is loading when either read is not current', () {
      expect(_build2(_ready(1), _stale(2)), isA<SectionLoading<String>>());
      expect(_build2(_loading(), _ready(2)), isA<SectionLoading<String>>());
    });

    test('is failed when either read failed, even beside a loading one', () {
      expect(_build2(_failed(), _ready(2)), isA<SectionFailed<String>>());
      expect(_build2(_loading(), _failed()), isA<SectionFailed<String>>());
    });
  });

  group('combine3', () {
    String build3(
      AnalysisQueryResult<int> a,
      AnalysisQueryResult<int> b,
      AnalysisQueryResult<int> c,
    ) => combine3(
      a,
      b,
      c,
      _revision,
      (a, b, c) => 'v$a$b$c',
    ).valueOrNull.toString();

    test('maps all three values when every read is ready', () {
      expect(build3(_ready(1), _ready(2), _ready(3)), 'v123');
    });

    test('is not ready when any read is not ready', () {
      expect(build3(_ready(1), _ready(2), _loading()), 'null');
      expect(build3(_ready(1), _failed(), _ready(3)), 'null');
    });
  });

  group('SectionState equality', () {
    test('equal values are equal and hash alike', () {
      expect(const SectionReady(1), const SectionReady(1));
      expect(const SectionReady(1).hashCode, const SectionReady(1).hashCode);
      expect(const SectionReady(1), isNot(const SectionReady(2)));
    });

    test('loading and failed sections of one type are equal', () {
      expect(const SectionLoading<int>(), const SectionLoading<int>());
      expect(const SectionFailed<int>(), const SectionFailed<int>());
      expect(const SectionLoading<int>(), isNot(const SectionFailed<int>()));
    });
  });
}
