import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

void main() {
  const sourceID = '00000000-0000-4000-8000-000000000002';

  final template = EntryTemplate(
    amount: Decimal.fromInt(-25),
    name: 'rent',
    sourceID: sourceID,
  );

  RecurringPlan plan({
    RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
    DateTime? anchor,
    DateTime? endDate,
    DateTime? lastResolvedDate,
  }) => RecurringPlan(
    template: template,
    frequency: frequency,
    anchor: anchor ?? DateTime.utc(2026, 1, 15),
    endDate: endDate,
    lastResolvedDate: lastResolvedDate ?? DateTime.utc(2026, 1, 15),
  );

  group('reference times', () {
    final monthly = plan();
    final tenOClock = DateTime.utc(2026, 2, 15, 10);

    test('next occurrence includes the reference day at any time', () {
      expect(
        monthly.nextOccurrence(onOrAfter: tenOClock),
        DateTime.utc(2026, 2, 15),
      );
    });

    test('occurrences judge both bounds by calendar day', () {
      final dates = monthly.occurrences(
        after: localDateTime(2026, 1, 15, 23, 30),
        upTo: localDateTime(2026, 3, 15),
      );

      expect(dates, [DateTime.utc(2026, 2, 15), DateTime.utc(2026, 3, 15)]);
    });
  });

  group('date normalization', () {
    test('a local anchor is stored as the utc midnight of its own day', () {
      final stored = plan(anchor: localDateTime(2026, 3, 15, 23, 30));

      expect(stored.anchor, DateTime.utc(2026, 3, 15));
      expect(stored.anchor.isUtc, isTrue);
    });

    test('the cursor and end date normalize too', () {
      final stored = plan(
        endDate: localDateTime(2026, 12, 31, 18),
        lastResolvedDate: localDateTime(2026, 3, 15, 9),
      );

      expect(stored.endDate, DateTime.utc(2026, 12, 31));
      expect(stored.lastResolvedDate, DateTime.utc(2026, 3, 15));
    });

    test('occurrences off a local anchor are utc midnights', () {
      final due =
          plan(
            anchor: localDateTime(2026, 3, 15),
            lastResolvedDate: localDateTime(2026, 3, 14),
          ).occurrences(
            after: DateTime.utc(2026, 3, 14),
            upTo: DateTime.utc(2026, 4, 20),
          );

      expect(due, [DateTime.utc(2026, 3, 15), DateTime.utc(2026, 4, 15)]);
      expect(due.every((date) => date.isUtc), isTrue);
    });

    test('the same calendar day anchors identically local or utc', () {
      expect(
        plan(anchor: localDateTime(2026, 3, 15)).anchor,
        plan(anchor: DateTime.utc(2026, 3, 15)).anchor,
      );
    });
  });

  group('nextOccurrence', () {
    test('returns the anchor when the reference precedes it', () {
      expect(
        plan().nextOccurrence(onOrAfter: DateTime.utc(2025, 12)),
        DateTime.utc(2026, 1, 15),
      );
    });

    test('is inclusive of a reference landing on an occurrence', () {
      expect(
        plan().nextOccurrence(onOrAfter: DateTime.utc(2026, 2, 15)),
        DateTime.utc(2026, 2, 15),
      );
    });

    test('skips forward to the first occurrence at or after the reference', () {
      expect(
        plan().nextOccurrence(onOrAfter: DateTime.utc(2026, 3)),
        DateTime.utc(2026, 3, 15),
      );
    });

    test('returns null once the end date is passed', () {
      final ending = plan(endDate: DateTime.utc(2026, 3, 20));

      expect(ending.nextOccurrence(onOrAfter: DateTime.utc(2026, 4)), isNull);
    });
  });

  group('occurrences', () {
    test('exclude the start and include the ceiling', () {
      final dates = plan().occurrences(
        after: DateTime.utc(2026, 1, 15),
        upTo: DateTime.utc(2026, 4, 15),
      );

      expect(dates, [
        DateTime.utc(2026, 2, 15),
        DateTime.utc(2026, 3, 15),
        DateTime.utc(2026, 4, 15),
      ]);
    });

    test('are capped by the end date when it precedes the ceiling', () {
      final dates = plan(
        endDate: DateTime.utc(2026, 3),
      ).occurrences(after: DateTime.utc(2026), upTo: DateTime.utc(2026, 6));

      expect(dates, [DateTime.utc(2026, 1, 15), DateTime.utc(2026, 2, 15)]);
    });

    test('are empty when the ceiling precedes the anchor', () {
      expect(
        plan().occurrences(
          after: DateTime.utc(2025),
          upTo: DateTime.utc(2025, 6),
        ),
        isEmpty,
      );
    });

    test('are empty when nothing falls in the window', () {
      expect(
        plan().occurrences(
          after: DateTime.utc(2026, 2, 16),
          upTo: DateTime.utc(2026, 3, 14),
        ),
        isEmpty,
      );
    });

    test('ascend and clamp from a month-end anchor', () {
      final dates = plan(anchor: DateTime.utc(2026, 1, 31)).occurrences(
        after: DateTime.utc(2026, 1, 31),
        upTo: DateTime.utc(2026, 4, 30),
      );

      expect(dates, [
        DateTime.utc(2026, 2, 28),
        DateTime.utc(2026, 3, 31),
        DateTime.utc(2026, 4, 30),
      ]);
    });

    test('follow the weekly stride', () {
      final dates = plan(frequency: RecurrenceFrequency.weekly).occurrences(
        after: DateTime.utc(2026, 1, 15),
        upTo: DateTime.utc(2026, 2, 5),
      );

      expect(dates, [
        DateTime.utc(2026, 1, 22),
        DateTime.utc(2026, 1, 29),
        DateTime.utc(2026, 2, 5),
      ]);
    });
  });

  group('isExhausted', () {
    test('is false without an end date', () {
      expect(plan().isExhausted(asOf: DateTime.utc(2030)), isFalse);
    });

    test('is false while the end date is still ahead', () {
      final ending = plan(
        endDate: DateTime.utc(2026, 6),
        lastResolvedDate: DateTime.utc(2026, 6, 2),
      );

      expect(ending.isExhausted(asOf: DateTime.utc(2026, 3)), isFalse);
    });

    test('is false when the cursor has not reached the end date', () {
      final ending = plan(
        endDate: DateTime.utc(2026, 3),
        lastResolvedDate: DateTime.utc(2026, 2),
      );

      expect(ending.isExhausted(asOf: DateTime.utc(2026, 6)), isFalse);
    });

    test('is true once the cursor has passed a bygone end date', () {
      final ending = plan(
        endDate: DateTime.utc(2026, 3),
        lastResolvedDate: DateTime.utc(2026, 3),
      );

      expect(ending.isExhausted(asOf: DateTime.utc(2026, 6)), isTrue);
    });

    test('is true once the cursor lands exactly on the end date', () {
      final ending = plan(
        endDate: DateTime.utc(2026, 3),
        lastResolvedDate: DateTime.utc(2026, 3),
      );

      expect(ending.isExhausted(asOf: DateTime.utc(2026, 3)), isTrue);
    });
  });

  test('the end date is reached at any local time of that day', () {
    final ending = plan(
      endDate: DateTime.utc(2026, 3, 15),
      lastResolvedDate: DateTime.utc(2026, 3, 15),
    );

    expect(ending.isExhausted(asOf: localDateTime(2026, 3, 15, 1)), isTrue);
  });

  test('resolvedAt advances only the cursor', () {
    final original = plan(endDate: DateTime.utc(2026, 9));
    final advanced = original.resolvedAt(DateTime.utc(2026, 5));

    expect(advanced.lastResolvedDate, DateTime.utc(2026, 5));
    expect(advanced.id, original.id);
    expect(advanced.anchor, original.anchor);
    expect(advanced.endDate, original.endDate);
    expect(advanced.template, original.template);
    expect(advanced.frequency, original.frequency);
  });

  test('the id is normalized and equality covers every field', () {
    final base = RecurringPlan(
      id: '00000000-0000-4000-8000-00000000000A',
      template: template,
      frequency: RecurrenceFrequency.monthly,
      anchor: DateTime.utc(2026, 1, 15),
      lastResolvedDate: DateTime.utc(2026, 1, 15),
    );

    expect(base.id, '00000000-0000-4000-8000-00000000000a');
    expect(base, base.resolvedAt(DateTime.utc(2026, 1, 15)));
    expect(base, isNot(base.resolvedAt(DateTime.utc(2026, 2))));
  });

  test('equal plans share a hash code', () {
    final base = plan();
    final same = base.resolvedAt(base.lastResolvedDate);
    final later = base.resolvedAt(DateTime.utc(2026, 2));

    expect(same.hashCode, base.hashCode);
    expect(later.hashCode, isNot(base.hashCode));
  });

  group('direct first step', () {
    List<DateTime> replayedSteps(RecurringPlan subject, int count) => [
      for (var i = 0; i < count; i++)
        subject.frequency.stepFrom(subject.anchor, i),
    ];

    test('next occurrence matches a replay from the anchor', () {
      final anchors = [DateTime.utc(2024, 1, 31), DateTime.utc(2024, 2, 29)];
      for (final frequency in RecurrenceFrequency.values) {
        for (final anchor in anchors) {
          final subject = plan(frequency: frequency, anchor: anchor);
          final steps = replayedSteps(subject, 200);
          for (var day = 0; day < 700; day += 3) {
            final target = addDays(anchor, day - 40);
            final expected = steps.firstWhere((d) => !d.isBefore(target));

            final actual = subject.nextOccurrence(onOrAfter: target);

            expect(
              actual,
              expected,
              reason: '${frequency.code} $anchor $target',
            );
          }
        }
      }
    });

    test('occurrences match a replay from the anchor', () {
      final anchor = DateTime.utc(2024, 1, 31);
      for (final frequency in RecurrenceFrequency.values) {
        final subject = plan(frequency: frequency, anchor: anchor);
        final steps = replayedSteps(subject, 200);
        final after = DateTime.utc(2024, 9, 30);
        final upTo = DateTime.utc(2025, 12, 31);
        final expected = steps
            .where((d) => d.isAfter(after) && !d.isAfter(upTo))
            .toList();

        final actual = subject.occurrences(after: after, upTo: upTo);

        expect(actual, expected, reason: '${frequency.code}');
      }
    });
  });
}
