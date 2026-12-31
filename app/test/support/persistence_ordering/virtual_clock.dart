import 'package:spendwise/boot/app_timer.dart';

class VirtualClock {
  final List<_VirtualTimer> _armed = [];

  Duration _now = Duration.zero;

  int _totalArmed = 0;

  int get armedCount => _armed.length;

  int get totalArmed => _totalArmed;

  Duration? get untilNextDue {
    if (_armed.isEmpty) return null;
    return _earliest().due - _now;
  }

  AppTimer arm(Duration delay, void Function() onFire) {
    final timer = _VirtualTimer(_now + delay, onFire, _armed.remove);
    _armed.add(timer);
    _totalArmed++;
    return timer;
  }

  void fireNext() {
    if (_armed.isEmpty) throw StateError('No timer is armed.');
    final timer = _earliest();
    _armed.remove(timer);
    _now = timer.due;
    timer.onFire();
  }

  void elapse(Duration duration) {
    final next = untilNextDue;
    if (next != null && duration >= next) {
      throw ArgumentError.value(duration, 'duration', 'reaches a due timer');
    }
    _now += duration;
  }

  _VirtualTimer _earliest() {
    var earliest = _armed.first;
    for (final timer in _armed) {
      if (timer.due < earliest.due) earliest = timer;
    }
    return earliest;
  }
}

class _VirtualTimer implements AppTimer {
  new(this.due, this.onFire, this._remove);

  final Duration due;

  final void Function() onFire;

  final void Function(_VirtualTimer) _remove;

  @override
  void cancel() => _remove(this);
}
