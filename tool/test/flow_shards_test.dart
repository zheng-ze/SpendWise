import 'package:test/test.dart';

import '../flow_shards.dart';
import '../integration_plan.dart';

void main() {
  for (final platform in FlowPlatform.values) {
    test('${platform.name} shards run every flow group exactly once', () {
      final shards = flowShards(platform);
      final sharded = shards.expand((shard) => shard);

      expect(shards, everyElement(isNotEmpty));
      expect(sharded, unorderedEquals(flowGroups.keys));
    });
  }

  test('the flow target imports and calls only the given groups', () {
    final source = flowTargetSource(const {
      'plans': FlowGroup(file: 'plan_flows.dart', function: 'planFlows'),
      'entries': FlowGroup(file: 'entry_flows.dart', function: 'entryFlows'),
    });

    expect(source, '''
import 'package:integration_test/integration_test.dart';

import '../../integration_test/flows/entry_flows.dart';
import '../../integration_test/flows/plan_flows.dart';
import '../../integration_test/support/flow_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  flowGroup('plans', planFlows);
  flowGroup('entries', entryFlows);
}
''');
  });
}
