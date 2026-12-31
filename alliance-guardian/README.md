# Alliance Guardian (Flutter starter)

A separate mobile companion for Alliance Travel. One app, two roles: Pilgrim and Guide.

## Current status
This is the first UI scaffold only. It does **not** yet scan, advertise, pair, or monitor Bluetooth devices. No proximity alert is simulated as a real alert.

## Product decisions
- Android and iOS target.
- Offline-first BLE pairing; no server required for proximity alerts.
- Approximate separation threshold: 30 m, calibrated from BLE RSSI rather than treated as an exact measurement.
- One app with Pilgrim and Guide modes.
- Arabic-first interface, with accessibility and large controls.

## Run
1. Install Flutter stable and Android Studio (Android SDK).
2. From this folder run:
   `flutter create . --platforms android,ios`
   (If prompted about existing files, preserve `lib/main.dart` and `pubspec.yaml`.)
3. Run `flutter pub get`.
4. Run `flutter run` on a physical phone.

For iOS builds, a Mac with Xcode is required.

## Next engineering steps
1. Add and review a BLE plugin/platform implementation.
2. Implement explicit local pairing and rotating session identifiers.
3. Add RSSI smoothing, hysteresis and sustained-loss timer.
4. Add local notifications, vibration and foreground/background handling.
5. Test Android↔Android, iPhone↔iPhone and cross-platform combinations on real devices, including locked-screen and crowded environments.

## Safety and platform limitations
BLE RSSI is not a reliable tape measure. Walls, crowds, phone placement and device models affect it. iOS and Android can restrict background BLE work. The app must say "weak signal" or "connection lost" rather than claim a guaranteed 30-metre boundary. It is a supplementary aid, not a replacement for headcounts or guide supervision.
