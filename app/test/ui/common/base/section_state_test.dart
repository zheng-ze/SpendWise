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

SectionState<String> _build(AnalysisQueryResult<int> read) =>
    sectionStateOf(read, _revision, (value) => 'v$value');

void main() {
  group('sectionStateOf', () {
    test('a ready read with a current value maps to Ready', () {
      final section = _build(_read(AnalysisQueryState.ready, value: 7));

      expect(section, const SectionReady('v7'));
      expect(section.valueOrNull, 'v7');
    });

    test('a loading read with a current value maps to Ready', () {
      final section = _build(_read(AnalysisQueryState.loading, value: 7));

      expect(section, const SectionReady('v7'));
    });

    test('a loading read without a value maps to Loading', () {
      final section = _build(_read(AnalysisQueryState.loading));

      expect(section, isA<SectionLoading<String>>());
      expect(section.valueOrNull, isNull);
    });

    test('a value from an older revision maps to Loading', () {
      final section = _build(
        _read(
          AnalysisQueryState.ready,
          value: 7,
          sourceRevision: _revision - 1,
        ),
      );

      expect(section, isA<SectionLoading<String>>());
    });

    test('a failed read maps to Failed', () {
      final section = _build(_read(AnalysisQueryState.failed));

      expect(section, isA<SectionFailed<String>>());
      expect(section.valueOrNull, isNull);
    });

    test('a failed read wins over a current value', () {
      final section = _build(_read(AnalysisQueryState.failed, value: 7));

      expect(section, isA<SectionFailed<String>>());
    });

    test('the mapper is not called without a current value', () {
      var calls = 0;
      sectionStateOf(_read(AnalysisQueryState.loading), _revision, (value) {
        calls++;
        return value;
      });

      expect(calls, 0);
    });
  });

  group('SectionReady', () {
    test('equal values are equal and hash alike', () {
      expect(const SectionReady(1), const SectionReady(1));
      expect(const SectionReady(1).hashCode, const SectionReady(1).hashCode);
      expect(const SectionReady(1), isNot(const SectionReady(2)));
    });
  });
}
