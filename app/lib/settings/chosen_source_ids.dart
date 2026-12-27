import 'package:domain/domain.dart' show normalizedID;
import 'package:equatable/equatable.dart';

class ChosenSourceIDs extends Equatable {
  new([Set<String> ids = const {}])
    : ids = Set.unmodifiable(ids.map(normalizedID));

  final Set<String> ids;

  @override
  List<Object?> get props => [ids];
}
