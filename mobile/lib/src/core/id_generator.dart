import 'dart:math';

import 'clock.dart';

class IdGenerator {
  IdGenerator({Clock? clock, Random? random})
    : _clock = clock ?? const SystemClock(),
      _random = random ?? Random.secure();

  final Clock _clock;
  final Random _random;
  int _counter = 0;

  /// Generates collision-free IDs even when called repeatedly in 1 millisecond.
  String nextId(String prefix) {
    _counter += 1;
    final ms = _clock.nowUtc().millisecondsSinceEpoch;
    final suffix = _random.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return '$prefix-$ms-$_counter-$suffix';
  }
}
