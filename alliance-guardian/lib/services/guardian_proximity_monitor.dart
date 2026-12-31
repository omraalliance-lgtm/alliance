import 'dart:math' as math;

/// Signal-only proximity estimator. It never converts RSSI into metres.
enum GuardianProximityState { nearby, weakSignal, separationSuspected }

/// Filters RSSI noise and applies sustained-loss hysteresis without distance claims.
class GuardianProximityMonitor {
  GuardianProximityMonitor({
    this.weakThresholdDbm = -85,
    this.recoveryThresholdDbm = -78,
    this.lossDuration = const Duration(seconds: 10),
    this.windowSize = 5,
    this.recoverySamples = 3,
  }) : assert(recoveryThresholdDbm > weakThresholdDbm),
       assert(windowSize > 0),
       assert(recoverySamples > 0);

  final int weakThresholdDbm;
  final int recoveryThresholdDbm;
  final Duration lossDuration;
  final int windowSize;
  final int recoverySamples;

  final List<int> _samples = [];
  DateTime? _weakSince;
  int _strongSamples = 0;
  GuardianProximityState _state = GuardianProximityState.nearby;

  GuardianProximityState get state => _state;
  int? get filteredRssi => _samples.isEmpty ? null : _median(_samples);

  GuardianProximityState addSample(int rssi, {DateTime? at}) {
    final now = at ?? DateTime.now();
    _samples.add(rssi);
    if (_samples.length > windowSize) _samples.removeAt(0);
    final filtered = _median(_samples);

    if (filtered <= weakThresholdDbm) {
      _strongSamples = 0;
      _weakSince ??= now;
      _state = now.difference(_weakSince!) >= lossDuration
          ? GuardianProximityState.separationSuspected
          : GuardianProximityState.weakSignal;
    } else if (filtered >= recoveryThresholdDbm) {
      _strongSamples++;
      if (_strongSamples >= recoverySamples) {
        _weakSince = null;
        _state = GuardianProximityState.nearby;
      }
    } else {
      _strongSamples = 0;
      if (_weakSince != null && now.difference(_weakSince!) >= lossDuration) {
        _state = GuardianProximityState.separationSuspected;
      }
    }
    return _state;
  }

  GuardianProximityState evaluate({DateTime? at}) {
    final now = at ?? DateTime.now();
    if (_weakSince != null && now.difference(_weakSince!) >= lossDuration) {
      _state = GuardianProximityState.separationSuspected;
    }
    return _state;
  }

  void reset() {
    _samples.clear();
    _weakSince = null;
    _strongSamples = 0;
    _state = GuardianProximityState.nearby;
  }

  int _median(List<int> values) {
    final sorted = List<int>.of(values)..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[middle];
    return ((sorted[middle - 1] + sorted[middle]) / 2).round();
  }
}
