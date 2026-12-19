import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/charts/line_chart_axis.dart';

const List<List<double>> sampleSeries = [
  [13120.4, 13500, 14210.75, 15888.2],
  [-420.5, -90, -1300.25],
  [-250, 40, 310.5, -15],
  [5.2, 5.9, 6.4],
  [987654.3, 1234567.8],
  [3, 3, 3],
];

const _wholeTolerance = 1e-9;

bool isWhole(double value) =>
    (value - value.roundToDouble()).abs() < _wholeTolerance;

bool isMultipleOf(double value, double step) => isWhole(value / step);

void main() {
  test('bounds enclose every value of the data', () {
    for (final series in sampleSeries) {
      final axis = lineChartAxis(series);
      for (final value in series) {
        expect(axis.minY <= value, isTrue);
        expect(axis.maxY >= value, isTrue);
      }
    }
  });

  test('bounds are whole multiples of the step', () {
    for (final series in sampleSeries) {
      final axis = lineChartAxis(series);
      expect(isWhole(axis.minY), isTrue);
      expect(isWhole(axis.maxY), isTrue);
      expect(isMultipleOf(axis.minY, axis.step), isTrue);
      expect(isMultipleOf(axis.maxY, axis.step), isTrue);
    }
  });

  test('the minimum is not zero for positive data', () {
    final axis = lineChartAxis([13120.4, 13500, 14210.75, 15888.2]);

    expect(axis.minY, greaterThan(0));
  });

  test('the minimum is zero when the data reaches zero', () {
    expect(lineChartAxis([0, 800, 1500]).minY, 0);
  });

  test('a flat series gets a non-empty span', () {
    final axis = lineChartAxis([14000, 14000, 14000]);

    expect(axis.maxY, greaterThan(axis.minY));
  });

  test('an all-zero series gives zero to one', () {
    final axis = lineChartAxis([0, 0, 0]);

    expect(axis.minY, 0);
    expect(axis.maxY, 1);
  });

  test('an empty series gives zero to one', () {
    final axis = lineChartAxis(const []);

    expect(axis.minY, 0);
    expect(axis.maxY, 1);
  });

  test('negative data is enclosed', () {
    final axis = lineChartAxis([-1300.25, -420.5, -90]);

    expect(axis.minY, lessThanOrEqualTo(-1300.25));
    expect(axis.maxY, greaterThanOrEqualTo(-90));
  });

  test('zero-crossing data is enclosed', () {
    final axis = lineChartAxis([-250, 40, 310.5]);

    expect(axis.minY, lessThanOrEqualTo(-250));
    expect(axis.maxY, greaterThanOrEqualTo(310.5));
  });

  test('a tiny span uses step one', () {
    final axis = lineChartAxis([5.2, 5.4]);

    expect(axis.step, 1);
  });

  test('the number of intervals stays within the maximum', () {
    for (final series in sampleSeries) {
      final axis = lineChartAxis(series);
      final intervals = (axis.maxY - axis.minY) / axis.step;
      expect(intervals, lessThanOrEqualTo(maxAxisIntervals + 1));
    }
  });

  test('axes with equal bounds and step are equal', () {
    expect(lineChartAxis([1, 50]), lineChartAxis([1, 50]));
    expect(lineChartAxis([1, 50]).hashCode, lineChartAxis([1, 50]).hashCode);
    expect(lineChartAxis([1, 50]), isNot(lineChartAxis([1, 5000])));
  });
}
