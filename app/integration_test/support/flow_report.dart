import 'package:integration_test/integration_test.dart';

import 'report_keys.dart';

void _record(
  IntegrationTestWidgetsFlutterBinding binding,
  String key,
  String name,
) {
  final report = binding.reportData ??= <String, dynamic>{};
  (report.putIfAbsent(key, () => <String>[]) as List<String>).add(name);
}

void recordDeclared(
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
) => _record(binding, declaredKey, name);

void recordPassed(IntegrationTestWidgetsFlutterBinding binding, String name) =>
    _record(binding, passedKey, name);

void recordGroup(
  Map<String, dynamic> report,
  String group,
  void Function() declare,
) {
  final declared =
      report.putIfAbsent(declaredKey, () => <String>[]) as List<String>;
  final before = declared.length;
  declare();
  final groups = report.putIfAbsent(
    groupsKey,
    () => <String, dynamic>{},
  ) as Map<String, dynamic>;
  groups[group] = declared.sublist(before);
}
