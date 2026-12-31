import 'package:flutter_test/flutter_test.dart';
import 'package:alliance_guardian/services/guardian_proximity_monitor.dart';

void main() {
  group('GuardianProximityMonitor', () {
    test('requires sustained weak signal before suspecting separation', () {
      final monitor = GuardianProximityMonitor(
        windowSize: 1,
        lossDuration: const Duration(seconds: 10),
      );
      final start = DateTime(2026, 1, 1);
      expect(monitor.addSample(-90, at: start), GuardianProximityState.weakSignal);
      expect(monitor.evaluate(at: start.add(const Duration(seconds: 9))),
          GuardianProximityState.weakSignal);
      expect(monitor.evaluate(at: start.add(const Duration(seconds: 10))),
          GuardianProximityState.separationSuspected);
    });

    test('requires repeated strong samples to recover', () {
      final monitor = GuardianProximityMonitor(windowSize: 1, recoverySamples: 3);
      final start = DateTime(2026, 1, 1);
      monitor.addSample(-90, at: start);
      monitor.evaluate(at: start.add(const Duration(seconds: 10)));
      expect(monitor.state, GuardianProximityState.separationSuspected);
      monitor.addSample(-70, at: start.add(const Duration(seconds: 11)));
      expect(monitor.state, GuardianProximityState.separationSuspected);
      monitor.addSample(-70, at: start.add(const Duration(seconds: 12)));
      expect(monitor.state, GuardianProximityState.separationSuspected);
      monitor.addSample(-70, at: start.add(const Duration(seconds: 13)));
      expect(monitor.state, GuardianProximityState.nearby);
    });

    test('median filter reduces one isolated weak sample', () {
      final monitor = GuardianProximityMonitor(windowSize: 3);
      final now = DateTime(2026, 1, 1);
      monitor.addSample(-65, at: now);
      monitor.addSample(-95, at: now.add(const Duration(seconds: 1)));
      monitor.addSample(-66, at: now.add(const Duration(seconds: 2)));
      expect(monitor.filteredRssi, -66);
      expect(monitor.state, GuardianProximityState.nearby);
    });
  });
}
