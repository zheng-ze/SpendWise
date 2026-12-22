import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/charts/category_map.dart';

import '../../../support/pump_app.dart';

const _selectTimeout = Timeout(Duration(seconds: 10));
const _tiles = [
  CategoryMapTile(
    label: 'Food',
    share: 0.9,
    shareText: '90.0%',
    color: Colors.orange,
  ),
  CategoryMapTile(
    label: 'Tea',
    share: 0.001,
    shareText: '0.1%',
    color: Colors.green,
  ),
];

void main() {
  group('CategoryMap', () {
    testWidgets(
      'a block shows its share text and selects its index when tapped',
      (tester) async {
        final selected = <int>[];
        await pumpApp(
          tester,
          Scaffold(
            body: CategoryMap(tiles: _tiles, onSelect: selected.add),
          ),
        );

        expect(find.textContaining('90.0%'), findsOneWidget);
        await tester.tap(find.textContaining('90.0%'));

        expect(selected, [0]);
      },
      timeout: _selectTimeout,
    );

    testWidgets(
      'a tile too small for its label is listed beside the map and selectable',
      (tester) async {
        final selected = <int>[];
        await pumpApp(
          tester,
          Scaffold(
            body: CategoryMap(tiles: _tiles, onSelect: selected.add),
          ),
        );

        final adjacent = find.textContaining('Tea');
        expect(adjacent, findsOneWidget);
        await tester.tap(adjacent);

        expect(selected, [1]);
      },
      timeout: _selectTimeout,
    );
  });
}
