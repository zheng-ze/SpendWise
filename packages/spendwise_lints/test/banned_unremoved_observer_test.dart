import 'package:spendwise_lints/src/rules/banned_unremoved_observer.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/lifecycle_rule_base.dart';

@reflectiveTest
class BannedUnremovedObserverTest extends LifecycleRuleTest {
  @override
  BannedUnremovedObserver createRule() => BannedUnremovedObserver();

  Future<void> test_reports_an_observer_that_is_never_removed() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> implements WidgetsBindingObserver {
  void initState() {
    WidgetsBinding.instance.addObserver(this);
  }

  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'addObserver', last: true);
  }

  Future<void> test_reports_a_removal_outside_dispose() async {
    const source =
        '''
$lifecycleClasses
class Screen extends State<StatefulWidget> implements WidgetsBindingObserver {
  void initState() {
    WidgetsBinding.instance.addObserver(this);
  }

  void detach() {
    WidgetsBinding.instance.removeObserver(this);
  }

  Widget build(BuildContext context) => Widget();
}
''';
    await expectReportIn(uiFile, source, 'addObserver', last: true);
  }

  Future<void> test_allows_a_removal_in_dispose_of_a_state() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> implements WidgetsBindingObserver {
  void initState() {
    WidgetsBinding.instance.addObserver(this);
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }

  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_a_removal_in_dispose_of_a_plain_class() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Watcher implements WidgetsBindingObserver {
  void start() {
    WidgetsBinding.instance.addObserver(this);
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
  }
}
''');
  }

  Future<void> test_allows_add_observer_on_another_registry() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Registry {
  void addObserver(Object observer) {}
}
class Screen extends State<StatefulWidget> {
  final registry = Registry();
  void initState() {
    registry.addObserver(this);
  }
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_an_observer_that_is_never_added() async {
    await expectCleanIn(uiFile, '''
$lifecycleClasses
class Screen extends State<StatefulWidget> implements WidgetsBindingObserver {
  Widget build(BuildContext context) => Widget();
}
''');
  }

  Future<void> test_allows_test_files() async {
    await expectCleanIn(testFile, '''
$lifecycleClasses
class Watcher implements WidgetsBindingObserver {
  void start() {
    WidgetsBinding.instance.addObserver(this);
  }
}
''');
  }

  String observer(String members) =>
      '''
$lifecycleClasses
class Screen extends State<StatefulWidget> implements WidgetsBindingObserver {
  $members
  Widget build(BuildContext context) => Widget();
}
''';

  Future<void> test_reports_a_cascaded_add_with_no_removal() => expectReportIn(
    uiFile,
    observer('''
void initState() {
    WidgetsBinding.instance..addObserver(this);
  }'''),
    'addObserver',
    last: true,
  );

  Future<void> test_allows_a_cascaded_removal() => expectCleanIn(
    uiFile,
    observer('''
void initState() {
    WidgetsBinding.instance..addObserver(this);
  }
  void dispose() {
    WidgetsBinding.instance..removeObserver(this);
  }'''),
  );

  Future<void> test_allows_a_removal_in_a_helper_called_by_dispose() =>
      expectCleanIn(
        uiFile,
        observer('''
void initState() {
    WidgetsBinding.instance.addObserver(this);
  }
  void dispose() {
    detach();
  }
  void detach() {
    WidgetsBinding.instance.removeObserver(this);
  }'''),
      );
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnremovedObserverTest);
  });
}
