import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'support/builders.dart';

Decimal money(int value) => Decimal.fromInt(value);

void main() {
  final a = uuid(1);
  final cat = uuid(3);
  final parent = uuid(4);
  final child = uuid(5);

  group('category resolution', () {
    test('includedInAnalysis honors entry and category exclusions', () {
      final ledger = LedgerState();
      ledger.addAccount(account(a));
      ledger.addCategory(category(cat, includeInAnalysis: false));
      ledger.addCategory(category(parent, includeInAnalysis: false));
      ledger.addCategory(category(child, parent: parent));

      expect(Accounting.includedInAnalysis(entry(sourceID: a), ledger), isTrue);
      expect(
        Accounting.includedInAnalysis(
          entry(sourceID: a, includeInAnalysis: false),
          ledger,
        ),
        isFalse,
      );
      expect(
        Accounting.includedInAnalysis(
          entry(sourceID: a, categoryID: cat),
          ledger,
        ),
        isFalse,
      );
      expect(
        Accounting.includedInAnalysis(
          entry(sourceID: a, categoryID: child),
          ledger,
        ),
        isFalse,
      );
    });

    test('resolveCategory reports each outcome as its own case', () {
      final ledger = LedgerState();
      ledger.addAccount(account(a));
      ledger.addCategory(category(cat));
      ledger.addCategory(category(parent, includeInAnalysis: false));
      ledger.addCategory(category(child, parent: parent));

      expect(
        Accounting.resolveCategory(entry(sourceID: a), ledger),
        isA<Uncategorized>(),
      );
      expect(
        Accounting.resolveCategory(
          entry(sourceID: a, categoryID: uuid(9)),
          ledger,
        ),
        isA<Uncategorized>(),
      );
      expect(
        Accounting.resolveCategory(
          entry(sourceID: a, categoryID: parent),
          ledger,
        ),
        isA<Excluded>(),
      );
      expect(
        Accounting.resolveCategory(
          entry(sourceID: a, categoryID: child),
          ledger,
        ),
        isA<Excluded>(),
      );
      expect(
        Accounting.resolveCategory(entry(sourceID: a, categoryID: cat), ledger),
        InCategory(cat),
      );
    });

    test('an excluded category resolves as excluded', () {
      final ledger = LedgerState();
      ledger.addAccount(account(a));
      ledger.addCategory(category(cat, includeInAnalysis: false));
      final excluded = entry(amount: money(-100), categoryID: cat, sourceID: a);

      expect(Accounting.resolveCategory(excluded, ledger), isA<Excluded>());
      expect(Accounting.includedInAnalysis(excluded, ledger), isFalse);
    });

    test('a child of an excluded parent resolves as excluded', () {
      final ledger = LedgerState();
      ledger.addAccount(account(a));
      ledger.addCategory(category(parent, includeInAnalysis: false));
      ledger.addCategory(category(child, parent: parent));
      final hidden = entry(amount: money(-100), categoryID: child, sourceID: a);

      expect(Accounting.resolveCategory(hidden, ledger), isA<Excluded>());
    });

    test('a missing category resolves as uncategorized', () {
      final ledger = LedgerState();
      ledger.addAccount(account(a));
      final dangling = entry(amount: money(-70), categoryID: cat, sourceID: a);

      expect(
        Accounting.resolveCategory(dangling, ledger),
        isA<Uncategorized>(),
      );
      expect(Accounting.includedInAnalysis(dangling, ledger), isTrue);
    });
  });

  group('CategoryResolution value equality', () {
    test('holds by case and id', () {
      expect(const Uncategorized(), const Uncategorized());
      expect(const Excluded(), const Excluded());
      expect(const Excluded(), isNot(const Uncategorized()));
      expect(InCategory(cat), InCategory(cat));
      expect(InCategory(cat), isNot(InCategory(parent)));
      expect(InCategory(cat).hashCode, InCategory(cat).hashCode);
    });

    test('each case rejects the others from the left', () {
      expect(const Excluded(), isNot(const Uncategorized()));
      expect(const Excluded(), isNot(InCategory(cat)));
      expect(const Uncategorized(), isNot(const Excluded()));
      expect(const Uncategorized(), isNot(InCategory(cat)));
      expect(InCategory(cat), isNot(const Excluded()));
      expect(InCategory(cat), isNot(const Uncategorized()));
    });

    test('InCategory hashCode separates different ids', () {
      expect(InCategory(cat).hashCode, isNot(InCategory(parent).hashCode));
    });

    test('InCategory normalizes its id', () {
      const upper = '6F1A2B3C-4D5E-6F70-8192-A3B4C5D6E7F8';
      const lower = '6f1a2b3c-4d5e-6f70-8192-a3b4c5d6e7f8';

      expect(InCategory(upper).id, lower);
      expect(InCategory(upper), InCategory(lower));
    });
  });

  group('CategoryResolution cases', () {
    test('Excluded and Uncategorized compare and describe by case', () {
      expect(const Excluded(), const Excluded());
      expect(const Excluded().hashCode, const Excluded().hashCode);
      expect(const Excluded(), isNot(const Uncategorized()));
      expect(const Excluded().toString(), 'Excluded()');
      expect(const Uncategorized(), const Uncategorized());
      expect(const Uncategorized().hashCode, const Uncategorized().hashCode);
      expect(const Uncategorized().toString(), 'Uncategorized()');
    });

    test('InCategory describes its id', () {
      expect(InCategory(cat).toString(), 'InCategory($cat)');
    });
  });
}
