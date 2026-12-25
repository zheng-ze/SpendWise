import 'package:domain/domain.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:test/test.dart';

import 'property_run_settings.dart';

const _runs = 100;

void main() {
  property('month windows partition a year, seed $propertySeed', () {
    forAll(
      integer(min: 1900, max: 2200),
      _expectPartition,
      seed: propertySeed,
      maxExamples: propertyRuns(_runs),
    );
  });
}

void _expectPartition(int year) {
  final windows = [
    for (var month = 1; month <= DateTime.monthsPerYear; month++)
      monthWindow(DateTime.utc(year, month)),
  ];
  final first = DateTime.utc(year);
  final next = DateTime.utc(year + 1);
  expect(windows.first.start, first);
  expect(windows.last.end, next);

  for (var day = first; day.isBefore(next); day = addDays(day, 1)) {
    final holding = windows.where((window) => window.contains(day));
    expect(holding, hasLength(1), reason: '$day');
  }
}
