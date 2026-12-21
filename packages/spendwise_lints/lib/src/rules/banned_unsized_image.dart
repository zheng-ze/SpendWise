import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:spendwise_lints/src/rules/money_support.dart';
import 'package:spendwise_lints/src/rules/widget_support.dart';

const _image = 'Image';
const _network = 'network';
const _decodedConstructors = {'network', 'file', 'memory'};
const _cacheWidth = 'cacheWidth';
const _cacheHeight = 'cacheHeight';
const _errorBuilder = 'errorBuilder';

class BannedUnsizedImage extends AnalysisRule {
  BannedUnsizedImage()
    : super(
        name: 'widg_8',
        description:
            'A network, file or memory Image decodes at full resolution unless '
            'it has a cache size, and a network Image without errorBuilder '
            'shows nothing on failure.',
      );

  static const LintCode code = LintCode(
    'widg_8',
    'WIDG-8: Image.network, Image.file and Image.memory without cacheWidth or '
        'cacheHeight, and Image.network without errorBuilder, are banned',
    correctionMessage:
        'Set a cache size in physical pixels, and errorBuilder on '
        'Image.network.',
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!isProductionFile(context.definingUnit.file.path)) return;
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (createdClassName(node) != _image) return;
    if (_isBanned(node)) rule.reportAtNode(node.constructorName);
  }

  bool _isBanned(InstanceCreationExpression node) {
    final constructor = node.constructorName.name?.name;
    if (!_decodedConstructors.contains(constructor)) return false;
    final arguments = node.argumentList;
    final hasCacheSize =
        namedArgumentOf(arguments, _cacheWidth) != null ||
        namedArgumentOf(arguments, _cacheHeight) != null;
    if (!hasCacheSize) return true;
    return constructor == _network &&
        namedArgumentOf(arguments, _errorBuilder) == null;
  }
}
