import 'package:spendwise_lints/src/rules/enum_requires_code.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/enum_rule_base.dart';

const _coded = '''
enum Kind {
  a(0),
  b(1);

  const Kind(this.code);

  final int code;

  static Kind fromCode(int code) => switch (code) {
    0 => a,
    1 => b,
    _ => a,
  };
}
''';

@reflectiveTest
class EnumRequiresCodeTest extends EnumRuleTest {
  @override
  EnumRequiresCode createRule() => EnumRequiresCode();

  Future<void> test_reports_an_enum_without_code() async {
    await expectReportIn(domainFile, '$kindEnum\n', 'Kind');
  }

  Future<void> test_reports_an_enum_without_from_code() async {
    const source = '''
enum Kind {
  a(0);

  const Kind(this.code);

  final int code;
}
''';
    await expectReportIn(settingsFile, source, 'Kind');
  }

  Future<void> test_reports_an_enum_with_a_static_code() async {
    const source = '''
enum Kind {
  a;

  static const int code = 0;

  static Kind fromCode(int code) => a;
}
''';
    await expectReportIn(mappersFile, source, 'Kind');
  }

  Future<void> test_reports_a_code_that_is_not_an_int_or_string() async {
    const source = '''
enum Kind {
  a(true);

  const Kind(this.code);

  final bool code;

  static Kind fromCode(bool code) => a;
}
''';
    await expectReportIn(domainFile, source, 'Kind');
  }

  Future<void> test_reports_a_from_code_that_returns_another_type() async {
    const source = '''
enum Kind {
  a(0);

  const Kind(this.code);

  final int code;

  static int fromCode(int code) => 0;
}
''';
    await expectReportIn(domainFile, source, 'Kind');
  }

  Future<void> test_allows_a_nullable_from_code() async {
    await expectCleanIn(settingsFile, '''
enum Kind {
  a(0);

  const Kind(this.code);

  final int code;

  static Kind? fromCode(int code) => a;
}
''');
  }

  Future<void> test_allows_code_and_from_code() async {
    await expectCleanIn(domainFile, _coded);
  }

  Future<void> test_allows_string_codes() async {
    await expectCleanIn(settingsFile, '''
enum Kind {
  a('a');

  const Kind(this.code);

  final String code;

  static Kind fromCode(String code) => a;
}
''');
  }

  Future<void> test_allows_other_layers() async {
    await expectCleanIn(uiFile, '$kindEnum\n');
  }

  Future<void> test_allows_the_store_layer() async {
    await expectCleanIn(storeFile, '$kindEnum\n');
  }

  Future<void> test_reports_a_code_field_with_another_name() async {
    const source = '''
enum Kind {
  a(0);

  const Kind(this.value);

  final int value;

  static Kind fromCode(int code) => a;
}
''';
    await expectReportIn(domainFile, source, 'Kind');
  }

  Future<void> test_reports_an_instance_from_code() async {
    const source = '''
enum Kind {
  a(0);

  const Kind(this.code);

  final int code;

  Kind fromCode(int code) => a;
}
''';
    await expectReportIn(domainFile, source, 'Kind');
  }

  Future<void> test_reports_a_decoder_with_another_name() async {
    const source = '''
enum Kind {
  a(0);

  const Kind(this.code);

  final int code;

  static Kind parse(int code) => a;
}
''';
    await expectReportIn(domainFile, source, 'Kind');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedMappersFile, '$kindEnum\n');
  }

  Future<void> test_allows_a_code_getter() async {
    await expectCleanIn(domainFile, '''
enum Kind {
  a;

  int get code => 1;
  static Kind fromCode(int code) => a;
}
''');
  }

  Future<void> test_allows_a_code_from_a_mixin() async {
    await expectCleanIn(domainFile, '''
mixin Coded { int get code => 1; }
enum Kind with Coded {
  a;

  static Kind fromCode(int code) => a;
}
''');
  }

  Future<void> test_reports_a_code_getter_of_another_type() async {
    await expectReportIn(domainFile, '''
enum Kind {
  a;

  double get code => 1;
  static Kind fromCode(int code) => a;
}
''', 'Kind');
  }

  Future<void> test_allows_a_primary_constructor_code() async {
    await expectCleanIn(domainFile, '''
enum Kind(final int code) {
  a(1);

  static Kind fromCode(int code) => a;
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(EnumRequiresCodeTest);
  });
}
