import 'dart:async';

abstract class AppTimer {
  void cancel();
}

typedef ArmTimer = AppTimer Function(Duration delay, void Function() onFire);

AppTimer armRealTimer(Duration delay, void Function() onFire) =>
    _RealTimer(delay, onFire);

class _RealTimer implements AppTimer {
  _RealTimer(Duration delay, void Function() onFire)
    : _timer = Timer(delay, onFire);

  final Timer _timer;

  @override
  void cancel() => _timer.cancel();
}
