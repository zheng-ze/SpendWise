import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/read_models/analysis_item_list.dart';
import 'package:domain/domain.dart';

class AnalysisScan {
  Object? _cachedSource;
  int? _cachedRevision;
  CategoryKind? _cachedKind;
  Set<String?>? _cachedBuckets;
  List<AnalysisItem> _cachedFiltered = const [];

  List<AnalysisItem> scan({
    required Object source,
    required List<AnalysisItem> items,
    required int itemsRevision,
    required CategoryKind kind,
    required Set<String?> buckets,
  }) {
    final isFresh =
        identical(_cachedSource, source) &&
        _cachedRevision == itemsRevision &&
        _cachedKind == kind &&
        _setEquals(_cachedBuckets, buckets);
    if (isFresh) return _cachedFiltered;

    _cachedSource = source;
    _cachedRevision = itemsRevision;
    _cachedKind = kind;
    _cachedBuckets = buckets;
    _cachedFiltered = items.filtered(kind: kind, buckets: buckets);
    return _cachedFiltered;
  }
}

bool _setEquals(Set<String?>? a, Set<String?> b) {
  if (a == null) return false;
  if (a.length != b.length) return false;
  return a.containsAll(b);
}
