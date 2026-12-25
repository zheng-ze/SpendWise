import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:spendwise_lints/src/banned_rule.dart';
import 'package:spendwise_lints/src/rules/ast_support.dart';
import 'package:spendwise_lints/src/rules/creation_support.dart';

const _image = 'Image';
const _network = 'network';
const _decodedConstructors = {'network', 'file', 'memory'};
const _cacheWidth = 'cacheWidth';
const _cacheHeight = 'cacheHeight';
const _errorBuilder = 'errorBuilder';

class BannedUnsizedImage extends BannedRule {
  BannedUnsizedImage()
    : super(
        'WIDG-8',
        banned:
            'Image.network, Image.file and Image.memory without cacheWidth or '
            'cacheHeight, and Image.network without errorBuilder',
        alternative:
            'set a cache size in physical pixels, and errorBuilder on '
            'Image.network',
        plural: true,
        description:
            'A network, file or memory Image decodes at full resolution unless '
            'it has a cache size, and a network Image without errorBuilder '
            'shows nothing on failure.',
      );

  @override
  void registerVisitors(RuleVisitorRegistry registry, RuleContext context) {
    _Visitor(this).register(registry, this);
  }
}

class _Visitor extends CreationVisitor {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCreation(Creation creation) {
    if (creation.className != _image) return;
    if (_isBanned(creation)) rule.reportAtNode(creation.head);
  }

  bool _isBanned(Creation creation) {
    final constructor = creation.name;
    if (!_decodedConstructors.contains(constructor)) return false;
    final arguments = creation.arguments;
    final hasCacheSize =
        namedArgumentOf(arguments, _cacheWidth) != null ||
        namedArgumentOf(arguments, _cacheHeight) != null;
    if (!hasCacheSize) return true;
    return constructor == _network &&
        namedArgumentOf(arguments, _errorBuilder) == null;
  }
}
