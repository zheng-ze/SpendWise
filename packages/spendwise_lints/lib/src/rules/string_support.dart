import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/dart/element/type_system.dart';

bool isStringType(DartType? type) =>
    type is InterfaceType && type.isDartCoreString;

bool isNullableType(TypeSystem typeSystem, DartType? type) =>
    type != null && type is! DynamicType && typeSystem.isNullable(type);
