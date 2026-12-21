abstract interface class Clock {
  DateTime nowUtc();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();
}

class FakeClock implements Clock {
  FakeClock(DateTime initial) : _current = initial.toUtc();

  DateTime _current;

  @override
  DateTime nowUtc() => _current;

  void advance(Duration duration) {
    _current = _current.add(duration);
  }

  void set(DateTime value) {
    _current = value.toUtc();
  }
}
