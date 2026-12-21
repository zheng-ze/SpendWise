import 'package:spendwise_lints/src/rules/banned_unvalidated_launch_url.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/package_root.dart';
import 'support/type_rule_base.dart';

const _seamFile = '$checkedPackageRoot/app/lib/ui/common/external_link.dart';

const _stubs = '''
Future<bool> launchUrl(Uri uri) async => true;
Future<bool> launchUrlString(String url) async => true;
Uri rawToUri(String raw) => Uri();
Uri validatedExternalUri(String raw) => Uri();
''';

String _program(String call) =>
    '''
$_stubs
void f(String raw, Uri uri) {
  $call
}
''';

@reflectiveTest
class BannedUnvalidatedLaunchUrlTest extends TypeRuleTest {
  @override
  BannedUnvalidatedLaunchUrl createRule() => BannedUnvalidatedLaunchUrl();

  Future<void> expectReported(String call, String name) =>
      expectReportIn(uiFile, _program(call), name, last: true);

  Future<void> test_reports_launchUrl_on_a_converted_uri() =>
      expectReported('launchUrl(rawToUri(raw));', 'launchUrl');

  Future<void> test_reports_launchUrl_on_a_variable() =>
      expectReported('launchUrl(uri);', 'launchUrl');

  Future<void> test_reports_launchUrlString() =>
      expectReported('launchUrlString(raw);', 'launchUrlString');

  Future<void> test_allows_launchUrl_on_a_validated_uri() =>
      expectCleanIn(uiFile, _program('launchUrl(validatedExternalUri(raw));'));

  Future<void> test_reports_launchUrl_on_a_receiver() async {
    await expectReportIn(
      uiFile,
      '''
class Launcher {
  void launchUrl(Uri uri) {}
}
void f(Launcher launcher, Uri uri) {
  launcher.launchUrl(uri);
}
''',
      'launchUrl',
      last: true,
    );
  }

  Future<void> test_allows_launchUrl_in_the_link_seam() =>
      expectCleanIn(_seamFile, _program('launchUrl(uri);'));

  Future<void> test_ignores_tests() =>
      expectCleanIn(testFile, _program('launchUrl(uri);'));

  Future<void> test_ignores_generated_files() =>
      expectCleanIn(generatedFile, _program('launchUrl(uri);'));
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnvalidatedLaunchUrlTest);
  });
}
