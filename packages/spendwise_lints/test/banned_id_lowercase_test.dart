import 'package:spendwise_lints/src/rules/banned_id_lowercase.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/enum_rule_base.dart';

@reflectiveTest
class BannedIdLowercaseTest extends EnumRuleTest {
  @override
  BannedIdLowercase createRule() => BannedIdLowercase();

  Future<void> test_reports_a_parameter_named_id() async {
    const source = 'String f(String id) => id.toLowerCase();';
    await expectReportIn(domainFile, source, 'id.toLowerCase()');
  }

  Future<void> test_reports_a_name_ending_in_id() async {
    const source = 'String f(String accountId) => accountId.toLowerCase();';
    await expectReportIn(mappersFile, source, 'accountId.toLowerCase()');
  }

  Future<void> test_reports_a_name_ending_in_upper_case_id() async {
    const source = 'String f(String parentID) => parentID.toLowerCase();';
    await expectReportIn(uiFile, source, 'parentID.toLowerCase()');
  }

  Future<void> test_reports_a_prefixed_id() async {
    const source = '''
class Entry { String id = ''; }
String f(Entry entry) => entry.id.toLowerCase();
''';
    await expectReportIn(domainFile, source, 'entry.id.toLowerCase()');
  }

  Future<void> test_reports_a_property_access_id() async {
    const source = '''
class Entry { String categoryId = ''; }
class Holder { Entry entry = Entry(); }
String f(Holder holder) => holder.entry.categoryId.toLowerCase();
''';
    await expectReportIn(
      domainFile,
      source,
      'holder.entry.categoryId.toLowerCase()',
    );
  }

  Future<void> test_reports_a_null_aware_id() async {
    const source = 'String? f(String? id) => id?.toLowerCase();';
    await expectReportIn(settingsFile, source, 'id?.toLowerCase()');
  }

  Future<void> test_allows_inside_normalized_id() async {
    await expectCleanIn(domainFile, '''
String normalizedID(String id) => id.toLowerCase();
''');
  }

  Future<void> test_allows_a_name() async {
    await expectCleanIn(domainFile, '''
String f(String name) => name.toLowerCase();
''');
  }

  Future<void> test_allows_a_query_and_an_attribute() async {
    await expectCleanIn(mappersFile, '''
String f(String query, String? partName) =>
    query.toLowerCase() + (partName?.toLowerCase() ?? '');
''');
  }

  Future<void> test_allows_names_that_only_end_in_id_letters() async {
    await expectCleanIn(domainFile, '''
String f(String paid, String valid) => paid.toLowerCase() + valid.toLowerCase();
''');
  }

  Future<void> test_allows_a_computed_receiver() async {
    await expectCleanIn(domainFile, '''
String clean(String value) => value;
String f(String id) => clean(id).toLowerCase();
''');
  }

  Future<void> test_allows_a_non_string_receiver() async {
    await expectCleanIn(domainFile, '''
class Id { String toLowerCase() => ''; }
String f(Id id) => id.toLowerCase();
''');
  }

  Future<void> test_ignores_test_files() async {
    await expectCleanIn(testFile, 'String f(String id) => id.toLowerCase();');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(
      generatedFile,
      'String f(String id) => id.toLowerCase();',
    );
  }

  Future<void> test_ignores_files_outside_lib() async {
    await expectCleanIn(
      outsideFile,
      'String f(String id) => id.toLowerCase();',
    );
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedIdLowercaseTest);
  });
}
