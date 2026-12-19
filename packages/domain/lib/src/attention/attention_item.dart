import 'package:decimal/decimal.dart';
import 'package:domain/src/accounting/decimal_text.dart';
import 'package:meta/meta.dart';

/// What the owner does to clear an [AttentionItem].
enum AttentionFix {
  chooseCategory(0);

  const AttentionFix(this.code);

  final int code;

  static AttentionFix fromCode(int code) {
    return switch (code) {
      0 => chooseCategory,
      _ => throw ArgumentError.value(code, 'code', 'Unknown AttentionFix'),
    };
  }
}

@immutable
sealed class AttentionItem {
  const AttentionItem();

  AttentionFix get fix;
}

/// An active income or expense entry that has no usable category, so its amount lands in the
/// uncategorized bucket.
@immutable
final class EntryWithoutCategory extends AttentionItem {
  const EntryWithoutCategory({
    required this.entryID,
    required this.name,
    required this.amount,
    required this.date,
  });

  final String entryID;
  final String name;
  final Decimal amount;
  final DateTime date;

  @override
  AttentionFix get fix => AttentionFix.chooseCategory;

  @override
  bool operator ==(Object other) =>
      other is EntryWithoutCategory &&
      other.entryID == entryID &&
      other.name == name &&
      other.amount == amount &&
      other.date == date;

  @override
  int get hashCode => Object.hash(entryID, name, amount, date);

  @override
  String toString() =>
      'EntryWithoutCategory($entryID, $name, ${decimalText(amount)}, $date)';
}
