import 'package:flutter_test/flutter_test.dart';

import '../../integration_test/support/flow_report.dart';
import '../../integration_test/support/flow_results.dart';
import '../../integration_test/support/report_keys.dart';

void main() {
  void declare(Map<String, dynamic> report, List<String> names) {
    final declared = report.putIfAbsent(declaredKey, () => <String>[]);
    (declared as List<String>).addAll(names);
  }

  test('a group holds only the flows its declaration added', () {
    final report = <String, dynamic>{};

    recordGroup(report, 'plans', () => declare(report, ['plan: a']));
    recordGroup(report, 'budgets', () => declare(report, ['budget: b']));

    expect(report[groupsKey], {
      'plans': ['plan: a'],
      'budgets': ['budget: b'],
    });
  });

  test('the results hold the groups and the passed flows', () {
    final results = flowResults({
      declaredKey: ['plan: a', 'plan: b'],
      groupsKey: {
        'plans': ['plan: a', 'plan: b'],
      },
      passedKey: ['plan: b'],
    });

    expect(results, {
      groupsKey: {
        'plans': ['plan: a', 'plan: b'],
      },
      passedKey: ['plan: b'],
    });
  });

  test('a run in which no flow passed has an empty passed list', () {
    final results = flowResults({
      declaredKey: ['plan: a'],
      groupsKey: {
        'plans': ['plan: a'],
      },
    });

    expect(results?[passedKey], isEmpty);
  });

  test('a run without declared flows has no results', () {
    expect(flowResults(null), isNull);
    expect(flowResults({}), isNull);
    expect(flowResults({declaredKey: <String>[]}), isNull);
  });
}
