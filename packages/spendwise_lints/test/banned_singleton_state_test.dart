import 'package:analyzer_testing/package_config_file_builder.dart';
import 'package:spendwise_lints/src/rules/banned_singleton_state.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/riverpod_rule_base.dart';

const _frameworkFile = '/home/test/framework/binding.dart';
const _projectLibraryFile = '/home/spendwise/lib/clock.dart';

const _frameworkSource = '''
class WidgetsBinding {
  static final instance = WidgetsBinding();
  static WidgetsBinding get current => instance;
}
class PlatformDispatcher {
  static PlatformDispatcher get instance => PlatformDispatcher();
}
''';

const _projectSource = '''
class Clock {
  static final instance = Clock();
  static int get limit => 3;
  int now() => 0;
}
class Wall {
  Wall.named();
  final Wall? instance = null;
}
''';

@reflectiveTest
class BannedSingletonStateTest extends RiverpodRuleTest {
  @override
  BannedSingletonState createRule() => BannedSingletonState();

  void addProjectLibrary() {
    final config = PackageConfigFileBuilder()
      ..add(name: 'spendwise', rootFolder: getFolder('/home/spendwise'));
    writeTestPackageConfig2(config: config);
    newFile(_projectLibraryFile, _projectSource);
  }

  void addFramework() => newFile(_frameworkFile, _frameworkSource);

  Future<void> test_reports_a_mutable_top_level_variable() async {
    await expectReportIn(uiFile, 'var counter = 0;', 'counter');
  }

  Future<void> test_reports_a_typed_top_level_variable() async {
    await expectReportIn(uiFile, 'int total = 0;', 'total');
  }

  Future<void> test_reports_a_late_top_level_variable() async {
    await expectReportIn(uiFile, 'late int ready;', 'ready');
  }

  Future<void> test_reports_each_variable_of_a_top_level_list() async {
    await expectReportsAt(uiFile, 'var first = 0, second = 1;', [
      'first',
      'second',
    ]);
  }

  Future<void>
  test_allows_final_const_and_late_final_top_level_variables() async {
    await expectCleanIn(
      uiFile,
      'final a = 0;\nconst b = 1;\nlate final int c;\nfinal int d = 3;',
    );
  }

  Future<void> test_reports_a_mutable_static_field() async {
    await expectReportIn(
      uiFile,
      'class Holder {\n  static int count = 0;\n}',
      'count',
    );
  }

  Future<void> test_reports_a_late_mutable_static_field() async {
    await expectReportIn(
      uiFile,
      'class Holder {\n  static late int pending;\n}',
      'pending',
    );
  }

  Future<void> test_allows_final_const_and_late_final_static_fields() async {
    await expectCleanIn(uiFile, '''
class Holder {
  static final a = 0;
  static const b = 1;
  static late final int c;
}''');
  }

  Future<void> test_allows_mutable_instance_fields_and_static_methods() async {
    await expectCleanIn(uiFile, '''
class Holder {
  int count = 0;
  static int twice(int value) => value * 2;
}''');
  }

  Future<void> test_reports_a_static_final_instance_field() async {
    await expectReportIn(
      uiFile,
      'class Service {\n  static final instance = Service();\n}',
      'instance',
    );
  }

  Future<void> test_reports_a_static_const_instance_field() async {
    await expectReportIn(
      uiFile,
      'class Service {\n  const Service();\n  static const instance = Service();\n}',
      'instance',
    );
  }

  Future<void> test_reports_a_static_instance_getter() async {
    await expectReportIn(
      uiFile,
      'class Service {\n  static Service get instance => Service();\n}',
      'instance',
    );
  }

  Future<void> test_allows_a_static_method_named_instance() async {
    await expectCleanIn(
      uiFile,
      'class Service {\n  static Service instance() => Service();\n}',
    );
  }

  Future<void> test_allows_a_static_getter_with_another_name() async {
    await expectCleanIn(
      uiFile,
      'class Service {\n  static Service get shared => Service();\n}',
    );
  }

  Future<void> test_reports_a_mutable_static_instance_field_once() async {
    await expectReportIn(
      uiFile,
      'class Service {\n  static Service? instance;\n}',
      'instance',
    );
  }

  Future<void> test_allows_an_instance_member_named_instance() async {
    await expectCleanIn(uiFile, '''
class Service {
  final int instance = 0;
  int get other => instance;
}
class Other {
  int get instance => 0;
}''');
  }

  Future<void>
  test_reports_access_to_a_project_singleton_in_the_same_file() async {
    const source = '''
class Clock {
  static final instance = Clock();
  int now() => 0;
}
int read() => Clock.instance.now();
''';
    newFile(uiFile, source);
    final declaration = source.indexOf('instance');
    final access = source.lastIndexOf('instance');
    await assertDiagnosticsInFile(uiFile, [
      lint(declaration, 'instance'.length),
      lint(access, 'instance'.length),
    ]);
  }

  Future<void>
  test_reports_access_to_a_singleton_of_another_project_library() async {
    addProjectLibrary();
    const source = '''
import 'package:spendwise/clock.dart';
int read() => Clock.instance.now();
''';
    await expectReportIn(uiFile, source, 'instance');
  }

  Future<void> test_reports_access_through_an_import_prefix() async {
    addProjectLibrary();
    const source = '''
import 'package:spendwise/clock.dart' as project;
int read() => project.Clock.instance.now();
''';
    await expectReportIn(uiFile, source, 'instance');
  }

  Future<void> test_allows_framework_singletons() async {
    addFramework();
    const source = '''
import 'file:///home/test/framework/binding.dart';
void use() {
  WidgetsBinding.instance;
  PlatformDispatcher.instance;
}
''';
    await expectCleanIn(uiFile, source);
  }

  Future<void>
  test_allows_access_to_a_project_static_with_another_name() async {
    addProjectLibrary();
    const source = '''
import 'package:spendwise/clock.dart';
int read() => Clock.limit;
''';
    await expectCleanIn(uiFile, source);
  }

  Future<void>
  test_allows_a_framework_library_whose_path_resembles_the_project_package() async {
    newFile('/home/test/package:spendwise/binding.dart', _frameworkSource);
    const source = '''
import 'file:///home/test/package:spendwise/binding.dart';
void use() {
  WidgetsBinding.instance;
}
''';
    await expectCleanIn(uiFile, source);
  }

  Future<void> test_allows_access_to_an_instance_member_named_instance() async {
    addProjectLibrary();
    const source = '''
import 'package:spendwise/clock.dart';
Wall? read(Wall wall) => wall.instance;
''';
    await expectCleanIn(uiFile, source);
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(
      testFile,
      'var counter = 0;\nclass A {\n  static int n = 0;\n  static final instance = A();\n}',
    );
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(
      generatedFile,
      'var counter = 0;\nclass A {\n  static int n = 0;\n  static final instance = A();\n}',
    );
  }

  Future<void> test_reports_a_private_singleton_behind_a_factory() =>
      expectReportIn(
        uiFile,
        '''
class Service {
  Service._();
  factory Service() => _shared;
  static final Service _shared = Service._();
}''',
        '_shared',
        last: true,
      );

  Future<void> test_reports_a_private_singleton_behind_a_getter() =>
      expectReportOnName(
        uiFile,
        '''
class Service {
  Service._();
  static final _shared = Service._();
  static Service get shared {
    return Service._shared;
  }
}''',
        '_shared =',
        '_shared',
      );

  Future<void> test_allows_a_preset_that_no_accessor_hands_out() =>
      expectCleanIn(uiFile, '''
class Style {
  Style._();
  factory Style() => Style._();
  static final standard = Style._();
  static final _sizes = <int>[];
  static List<int> get sizes => _sizes;
}''');
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedSingletonStateTest);
  });
}
