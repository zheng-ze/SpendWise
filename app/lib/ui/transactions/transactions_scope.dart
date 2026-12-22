import 'package:equatable/equatable.dart';

class TransactionsScope extends Equatable {
  const new({required this.title, required this.scopeIDs});

  final String title;
  final Set<String> scopeIDs;

  @override
  List<Object?> get props => [title, scopeIDs];
}
