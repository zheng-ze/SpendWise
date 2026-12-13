import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/breakdowns/analysis_category_scope.dart';
import 'package:spendwise/ui/stats/category_detail/category_scope.dart';

void main() {
  const foodID = 'a0000000-0000-0000-0000-000000000001';
  const hawkerID = 'a0000000-0000-0000-0000-000000000002';
  const cafeID = 'a0000000-0000-0000-0000-000000000003';
  const transportID = 'a0000000-0000-0000-0000-000000000004';

  final state = LedgerState(
    categories: {
      foodID: TransactionCategory(
        id: foodID,
        name: 'Food',
        kind: CategoryKind.expense,
        colorHex: '#FF0000',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'restaurant',
      ),
      hawkerID: TransactionCategory(
        id: hawkerID,
        name: 'Hawker',
        kind: CategoryKind.expense,
        colorHex: '#00FF00',
        includeInAnalysis: true,
        parentID: foodID,
        symbol: 'ramen_dining',
      ),
      cafeID: TransactionCategory(
        id: cafeID,
        name: 'Cafe',
        kind: CategoryKind.expense,
        colorHex: '#00FFFF',
        includeInAnalysis: true,
        parentID: foodID,
        symbol: 'local_cafe',
      ),
      transportID: TransactionCategory(
        id: transportID,
        name: 'Transport',
        kind: CategoryKind.expense,
        colorHex: '#0000FF',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'directions_bus',
      ),
    },
  );

  test('all scope matches the main category plus every child', () {
    final result = matchingCategoryIDs(foodID, const AllScope(), state);

    expect(result, {foodID, hawkerID, cafeID});
  });

  test('all scope excludes an unrelated category', () {
    final result = matchingCategoryIDs(foodID, const AllScope(), state);

    expect(result.contains(transportID), false);
  });

  test('sub scope matches only the given subcategory id', () {
    final result = matchingCategoryIDs(foodID, const SubScope(hawkerID), state);

    expect(result, {hawkerID});
  });

  test('sub scope with the null bucket matches only uncategorized', () {
    final result = matchingCategoryIDs(foodID, const SubScope(null), state);

    expect(result, {null});
  });

  test('direct scope matches only the parent id, not its children', () {
    final result = matchingCategoryIDs(foodID, const DirectScope(), state);

    expect(result, {foodID});
    expect(result.contains(hawkerID), false);
    expect(result.contains(cafeID), false);
  });

  test('direct scope differs from all scope when children exist', () {
    final direct = matchingCategoryIDs(foodID, const DirectScope(), state);
    final all = matchingCategoryIDs(foodID, const AllScope(), state);

    expect(direct, isNot(equals(all)));
  });

  test('analysis subcategory scope normalizes its identity', () {
    final scope = AnalysisCategoryScope.subcategory(
      'A0000000-0000-4000-8000-000000000001',
    );

    final normalized = AnalysisCategoryScope.subcategory(
      'a0000000-0000-4000-8000-000000000001',
    );
    expect(scope, normalized);
    expect(scope.hashCode, normalized.hashCode);
  });

  test('analysis root scopes construct their public variants', () {
    const all = AnalysisCategoryScope.all();
    const direct = AnalysisCategoryScope.direct();

    expect(all, isA<AllCategoryScope>());
    expect(direct, isA<DirectCategoryScope>());
  });

  group('resolvedSubName', () {
    test('is null without a sub id', () {
      expect(resolvedSubName(null, state), isNull);
    });

    test('returns the sub category name', () {
      expect(resolvedSubName(hawkerID, state), 'Hawker');
    });

    test('is null for an unknown sub id', () {
      expect(
        resolvedSubName('a0000000-0000-0000-0000-0000000000ff', state),
        isNull,
      );
    });
  });

  group('scopeCaption', () {
    test('an all scope shows the main name', () {
      expect(scopeCaption('Food', const AllScope(), state), 'Food');
    });

    test('a direct scope marks direct spending', () {
      expect(scopeCaption('Food', const DirectScope(), state), 'Food › Direct');
    });

    test('a sub scope shows the sub name', () {
      expect(
        scopeCaption('Food', const SubScope(hawkerID), state),
        'Food › Hawker',
      );
    });

    test('a sub scope without a known sub shows Uncategorized', () {
      expect(
        scopeCaption('Food', const SubScope(null), state),
        'Food › Uncategorized',
      );
    });
  });
}
