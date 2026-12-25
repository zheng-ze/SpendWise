import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';

const _unnamedConstructor = 'new';

final class Creation {
  Creation._(this.node, this.head, this.name, this.arguments);

  final Expression node;
  final AstNode head;
  final String? name;
  final ArgumentList arguments;

  DartType? get type => node.staticType;

  String? get className => switch (type) {
    final InterfaceType type => type.element.name,
    _ => null,
  };
}

Creation? creationOf(AstNode? node) => switch (node) {
  InstanceCreationExpression() => Creation._(
    node,
    node.constructorName,
    _namedOrNull(node.constructorName.name?.name),
    node.argumentList,
  ),
  DotShorthandConstructorInvocation() => Creation._(
    node,
    node.constructorName,
    _namedOrNull(node.constructorName.name),
    node.argumentList,
  ),
  _ => null,
};

String? _namedOrNull(String? name) => name == _unnamedConstructor ? null : name;

abstract class CreationVisitor extends SimpleAstVisitor<void> {
  void visitCreation(Creation creation);

  void register(RuleVisitorRegistry registry, AnalysisRule rule) {
    registry
      ..addInstanceCreationExpression(rule, this)
      ..addDotShorthandConstructorInvocation(rule, this);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) =>
      visitCreation(creationOf(node)!);

  @override
  void visitDotShorthandConstructorInvocation(
    DotShorthandConstructorInvocation node,
  ) => visitCreation(creationOf(node)!);
}
