import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

// MARK: - Scope

@immutable
sealed class AnalysisCategoryScope {
  const AnalysisCategoryScope();

  // MARK: - Factories

  const factory AnalysisCategoryScope.all() = AllCategoryScope;

  const factory AnalysisCategoryScope.direct() = DirectCategoryScope;

  factory AnalysisCategoryScope.subcategory(String subID) = SubCategoryScope;
}

// MARK: - Variants

class AllCategoryScope extends AnalysisCategoryScope with Equatable {
  const AllCategoryScope();

  @override
  List<Object?> get props => [];
}

class DirectCategoryScope extends AnalysisCategoryScope with Equatable {
  const DirectCategoryScope();

  @override
  List<Object?> get props => [];
}

@immutable
class SubCategoryScope extends AnalysisCategoryScope with Equatable {
  SubCategoryScope(String subID) : subID = normalizedID(subID);

  final String subID;

  @override
  List<Object?> get props => [subID];
}
