import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/plans/plan_cash_flow/plans_cash_flow_axis.dart';

const List<List<double>> sampleSeries = [
  [13120.4, 13500, 14210.75, 15888.2],
  [-420.5, -90, -1300.25],
  [-250, 40, 310.5, -15],
  [5.2, 5.9, 6.4],
  [987654.3, 1234567.8],
  [3, 3, 3],
];

bool isWhole(double value) => value == value.roundToDouble();

bool isMultipleOf(double value, double step) => isWhole(value / step);

void main() {
  test('bounds enclose every value of the data', () {
    for (final series in sampleSeries) {
      final axis = plansCashFlowAxis(series);
      for (final value in series) {
        expect(axis.minY <= value, isTrue);
        expect(axis.maxY >= value, isTrue);
      }
    }
  });

  test('bounds are whole multiples of the step', () {
    for (final series in sampleSeries) {
      final axis = plansCashFlowAxis(series);
      expect(isWhole(axis.minY), isTrue);
      expect(isWhole(axis.maxY), isTrue);
      expect(isMultipleOf(axis.minY, axis.step), isTrue);
      expect(isMultipleOf(axis.maxY, axis.step), isTrue);
    }
  });

  test('the minimum is not zero for positive data', () {
    final axis = plansCashFlowAxis([13120.4, 13500, 14210.75, 15888.2]);

    expect(axis.minY, greaterThan(0));
  });

  test('the minimum is zero when the data reaches zero', () {
    expect(plansCashFlowAxis([0, 800, 1500]).minY, 0);
  });

  test('a flat series gets a non-empty span', () {
    final axis = plansCashFlowAxis([14000, 14000, 14000]);

    expect(axis.maxY, greaterThan(axis.minY));
  });

  test('an all-zero series gives zero to one', () {
    final axis = plansCashFlowAxis([0, 0, 0]);

    expect(axis.minY, 0);
    expect(axis.maxY, 1);
  });

  test('an empty series gives zero to one', () {
    final axis = plansCashFlowAxis(const []);

    expect(axis.minY, 0);
    expect(axis.maxY, 1);
  });

  test('negative data is enclosed', () {
    final axis = plansCashFlowAxis([-1300.25, -420.5, -90]);

    expect(axis.minY, lessThanOrEqualTo(-1300.25));
    expect(axis.maxY, greaterThanOrEqualTo(-90));
  });

  test('zero-crossing data is enclosed', () {
    final axis = plansCashFlowAxis([-250, 40, 310.5]);

    expect(axis.minY, lessThanOrEqualTo(-250));
    expect(axis.maxY, greaterThanOrEqualTo(310.5));
  });

  test('a tiny span uses step one', () {
    final axis = plansCashFlowAxis([5.2, 5.4]);

    expect(axis.step, 1);
  });

  test('the number of intervals stays within the maximum', () {
    for (final series in sampleSeries) {
      final axis = plansCashFlowAxis(series);
      final intervals = (axis.maxY - axis.minY) / axis.step;
      expect(intervals, lessThanOrEqualTo(maxAxisIntervals + 1));
    }
  });

  test('axes with equal bounds and step are equal', () {
    expect(plansCashFlowAxis([1, 50]), plansCashFlowAxis([1, 50]));
    expect(
      plansCashFlowAxis([1, 50]).hashCode,
      plansCashFlowAxis([1, 50]).hashCode,
    );
    expect(plansCashFlowAxis([1, 50]), isNot(plansCashFlowAxis([1, 5000])));
  });
}
