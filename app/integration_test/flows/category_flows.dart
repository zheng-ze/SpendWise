import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/flow_app.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/app_robot.dart';
import '../support/robots/form_robot.dart';
import '../support/seed.dart';

const _category = 'Flow hobbies';
const _entry = 'Flow paint set';

void categoryFlows() {
  flowTest('category', 'create, bin, restore, purge', _lifecycle);
}

Future<void> _bin(AppRobot robot, String id) async {
  await robot.openCategories();
  await robot.swipeLeft(find.byKey(ValueKey('category-$id')));
  await robot.confirmDelete();
  await robot.back();
}

Future<void> _lifecycle(WidgetTester tester, FlowApp app) async {
  final robot = AppRobot(tester);
  await robot.openCategories();
  await robot.tapText('Add category');
  await robot.typeInto('Name', _category);
  await robot.tapButton('Save category');
  await robot.back();
  final category = app.ledger.categoryNamed(_category);
  seedEntry(app, _entry, '-9', categoryID: category.id);

  await _bin(robot, category.id);
  await app.relaunch();
  expect(app.ledger.entryNamed(_entry).categoryID, category.id);

  await robot.openRecycleBin();
  await robot.swipeRight(robot.shownText(_category));
  await robot.back();
  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.categoryNamed(_category).id, category.id);
    await robot.openCategories();
    await robot.scrollTo(robot.shownText(_category));
    await robot.back();
  });

  await _bin(robot, category.id);
  await robot.openRecycleBin();
  await robot.swipeLeft(robot.shownText(_category));
  await robot.confirmDelete();
  await app.relaunch();
  final purged = app.ledger.state.categories[category.id];
  expect(purged?.lifecycle, isNot(LifecycleState.archived));
  expect(app.ledger.entryNamed(_entry).categoryID, category.id);
}
