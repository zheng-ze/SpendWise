import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/ui/transactions/top_categories_section.dart';
import 'package:spendwise/ui/transactions/top_categories_view_state.dart';

void main() {
  group('topCategoryShareFraction', () {
    test('maps zero percent to zero', () {
      expect(topCategoryShareFraction(Decimal.zero), 0.0);
    });

    test('maps a mid percent to its fraction', () {
      expect(topCategoryShareFraction(Decimal.parse('25')), 0.25);
    });

    test('maps exactly 100 percent to one', () {
      expect(topCategoryShareFraction(Decimal.fromInt(100)), 1.0);
    });

    test('clamps a percent above 100 to one', () {
      expect(topCategoryShareFraction(Decimal.fromInt(250)), 1.0);
    });
  });

  group('historyTopCategoriesBodyOf', () {
    test('passes a value body through', () {
      const body = TopCategoriesCompactBody();
      const state = TopCategoriesViewState(body: body);

      final result = historyTopCategoriesBodyOf(const AsyncData(state));

      expect(result, same(body));
    });

    test('maps an error with no value to the error body', () {
      final value = AsyncError<TopCategoriesViewState>(
        StateError('failed'),
        StackTrace.empty,
      );

      expect(historyTopCategoriesBodyOf(value), isA<TopCategoriesErrorBody>());
    });

    test('maps loading with no value to the loading body', () {
      const value = AsyncLoading<TopCategoriesViewState>();

      expect(
        historyTopCategoriesBodyOf(value),
        isA<TopCategoriesLoadingBody>(),
      );
    });
  });
}
