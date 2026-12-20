import 'package:domain/src/unknown_code.dart';

enum LifecycleState {
  active(0),
  archived(1),
  referenceOnly(2),

  tombstoned(3);

  const LifecycleState(this.code);

  final int code;

  static LifecycleState fromCode(int code) {
    return switch (code) {
      0 => active,
      1 => archived,
      2 => referenceOnly,
      3 => tombstoned,
      _ => throw UnknownCode(code, 'LifecycleState'),
    };
  }

  String get label => switch (this) {
    active => 'active',
    archived => 'archived',
    referenceOnly => 'referenceOnly',
    tombstoned => 'tombstoned',
  };

  bool get isActive => this == active;

  bool isAtLeastAsAliveAs(LifecycleState other) => code <= other.code;
}
