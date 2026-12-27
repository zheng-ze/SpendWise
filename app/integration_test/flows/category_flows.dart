import 'package:domain/domain.dart';

import '../support/expectations.dart';
import '../support/flow_test.dart';
import '../support/ledger_queries.dart';
import '../support/robots/settings_robot.dart';
import '../support/seed.dart';

const _category = 'Flow hobbies';
const _entry = 'Flow paint set';

void categoryFlows() {
  flowTest('category', 'create, bin, restore, purge', _lifecycle);
}

Future<void> _lifecycle(FlowApp app) async {
  final settings = SettingsRobot(app);
  await settings.addCategory(_category);
  final category = app.ledger.categoryNamed(_category);
  await seedEntry(app, _entry, '-9', categoryID: category.id);

  await settings.binCategory(category.id);
  await app.relaunch();
  expect(app.ledger.entryNamed(_entry).categoryID, category.id);

  await settings.openRecycleBin();
  await settings.restoreFromBin(_category);
  await settings.leaveRecycleBin();
  await app.verifyAcrossRelaunch(() async {
    expect(app.ledger.categoryNamed(_category).id, category.id);
    await settings.expectCategory(_category);
  });

  await settings.binCategory(category.id);
  await settings.openRecycleBin();
  await settings.purgeFromBin(_category);
  await app.relaunch();
  final purged = app.ledger.state.categories[category.id];
  expect(purged?.lifecycle, isNot(LifecycleState.archived));
  expect(app.ledger.entryNamed(_entry).categoryID, category.id);
}
