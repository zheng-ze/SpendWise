/// The only place a test may build a device-local `DateTime`, to prove that code normalizes local
/// input to UTC.
DateTime localDateTime(
  int year, [
  int month = 1,
  int day = 1,
  int hour = 0,
  int minute = 0,
  int second = 0,
  int millisecond = 0,
]) => DateTime(year, month, day, hour, minute, second, millisecond);
