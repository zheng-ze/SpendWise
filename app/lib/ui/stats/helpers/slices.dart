import 'dart:ui' show Color;

import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:analysis/read_models/synthetic_buckets.dart';
import 'package:decimal/decimal.dart';
import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:spendwise/ui/format/analysis_bucket_name.dart';
import 'package:spendwise/ui/format/color_hex.dart';

const _uncategorizedSymbol = 'help_outline';
const _syntheticTransferSymbol = 'swap_horiz';

const _fractionScale = 12;

// MARK: - Slice
@immutable
class Slice {
  const Slice({
    required this.bucketID,
    required this.amount,
    required this.fraction,
    required this.name,
    required this.symbolName,
    required this.color,
  });

  final String? bucketID;

  final Decimal amount;
  final Decimal fraction;
  final String name;
  final String symbolName;
  final Color color;

  bool get isNavigable => bucketID != null && !isSynthetic;

  bool get isSynthetic =>
      bucketID != null &&
      syntheticTransferExpenseAccountType(bucketID!) != null;
}

// MARK: - Helpers
List<Slice> slices(
  List<AnalysisItem> items,
  CategoryKind kind,
  DateRange window,
  LedgerView state,
) {
  final filtered = items.where(
    (item) => item.kind == kind && window.contains(item.date),
  );
  final sums = rollUp(filtered.toList(), state);

  final total = sums.values.fold(Decimal.zero, (sum, amount) => sum + amount);

  final result = [
    for (final entry in sums.entries)
      _slice(entry.key, entry.value, total, state),
  ];
  result.sort((a, b) => b.amount.compareTo(a.amount));
  return result;
}

Slice _slice(
  String? bucketID,
  Decimal amount,
  Decimal total,
  LedgerView state,
) {
  final fraction = total == Decimal.zero
      ? Decimal.zero
      : (amount / total).toDecimal(scaleOnInfinitePrecision: _fractionScale);

  final category = bucketID == null ? null : state.categories[bucketID];
  final syntheticType = bucketID == null
      ? null
      : syntheticTransferExpenseAccountType(bucketID);

  final String name;
  final String symbolName;
  final Color color;
  if (category != null) {
    name = category.name;
    symbolName = category.symbol;
    color = parseColorHex(category.colorHex);
  } else if (syntheticType != null) {
    name = analysisBucketName(bucketID);
    symbolName = _syntheticTransferSymbol;
    color = colorHexFallback;
  } else {
    name = uncategorizedName;
    symbolName = _uncategorizedSymbol;
    color = colorHexFallback;
  }

  return Slice(
    bucketID: bucketID,
    amount: amount,
    fraction: fraction,
    name: name,
    symbolName: symbolName,
    color: color,
  );
}
