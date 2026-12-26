import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final todayProvider = Provider<DateTime>((ref) {
  return startOfDayUtc(ref.watch(clockProvider)());
});
