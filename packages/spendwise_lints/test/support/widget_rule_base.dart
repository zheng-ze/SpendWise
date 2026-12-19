import 'enum_rule_base.dart';

export 'enum_rule_base.dart' show generatedFile, testFile, uiFile;

/// A stand-in for Flutter's `Widget`, since the rule matches the type by name.
const widgetClasses = '''
class Widget {}
class Text extends Widget {}
''';

abstract class WidgetRuleTest extends EnumRuleTest {}
