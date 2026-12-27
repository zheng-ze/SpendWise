import 'report_keys.dart';

Map<String, Object?>? flowResults(Map<String, dynamic>? report) {
  final declared = report?[declaredKey] as List<dynamic>? ?? const [];
  if (declared.isEmpty) return null;
  return {
    groupsKey: report?[groupsKey],
    passedKey: report?[passedKey] ?? const <String>[],
  };
}
