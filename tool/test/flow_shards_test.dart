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
}
