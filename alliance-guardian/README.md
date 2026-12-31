# Alliance Guardian

A separate Flutter mobile companion for Alliance Travel. One app, two roles: **Pilgrim** and **Guide**.

## Current implementation status

- [x] Arabic role selection and separate Pilgrim / Guide screens.
- [x] BLE dependency: `bluetooth_low_energy: ^6.2.1`.
- [x] Foreground BLE discovery filtered by the Guardian service UUID.
- [x] Guide publishes a GATT service and advertises its public service UUID.
- [x] Pilgrim can connect to a discovered Guide and resolve the heartbeat characteristic.
- [x] Pilgrim sends a foreground heartbeat every 2 seconds.
- [x] Guide receives heartbeat writes and marks the stream as missing after 10 seconds without a message.
- [x] RSSI median filter and sustained weak-signal state machine added to the Pilgrim screen.
- [x] Unit tests added for weak-signal duration, recovery hysteresis and isolated RSSI spikes.
- [x] Foreground alert feedback added on both roles using system alert sound and haptic feedback when separation is first suspected.
- [x] Pilgrim RSSI monitoring is scoped to the currently connected Guide, so unrelated nearby Guardian devices cannot trigger its separation state.
- [x] GitHub Actions workflow added to run Flutter dependency resolution, static analysis and unit tests on Guardian changes.
- [x] Per-session random pairing key transferred locally by QR code (Guide displays; Pilgrim scans and validates).
- [x] Encrypted session messages with AES-256-GCM authentication and replay protection.
- [ ] Two-sided identity confirmation and production security review.
- [ ] System notifications that can appear when the app is backgrounded, plus reconnect workflow.
- [ ] Verify sound/haptic behavior on physical Android and iPhone devices.
- [ ] Real device calibration of RSSI thresholds; current defaults are development values, not a validated 30 m boundary.
- [ ] Android/iOS runner projects, platform permission configuration, build and physical-device tests.
- [ ] Background execution and real-device test matrix.

**Honest status:** the foreground BLE code and pure-Dart proximity logic are in the repository, but they have not been built or run on physical phones in this workspace. System sound and haptic feedback are foreground-only best-effort feedback, not guaranteed background notifications. This is an engineering test, not a finished safety feature. The heartbeat is a simple marker byte, not authentication or encryption. The RSSI estimator only signals weak radio conditions; it cannot determine an exact distance.

## Product decisions

- Android and iOS target; one app with Pilgrim and Guide modes.
- Offline local BLE session; no internet account or backend required.
- Approximate separation target: 30 m. RSSI is not a reliable distance measurement.
- Arabic-first interface and Alliance Travel visual identity.
- No names or phone numbers in BLE advertisements.

## BLE implementation

The foreground transport uses `bluetooth_low_energy` 6.2.1:
- Pilgrim: Central scans, connects, discovers GATT, then writes a heartbeat every two seconds.
- Guide: Peripheral publishes the service and receives heartbeat writes.
- Guide UI marks heartbeat as missing after 10 seconds without a message and triggers one foreground system alert/haptic on the state transition. Pilgrim similarly triggers one foreground alert/haptic when sustained weak RSSI becomes separation-suspected.
- Pilgrim reads RSSI from the active BLE connection every two seconds, applies a rolling median, enters weak-signal state below a development threshold, and suspects separation only after sustained weak readings. Recovery requires repeated stronger readings.
- These signal thresholds are adjustable development defaults. They are not equivalent to metres and are not field-calibrated.
- Advertisement contains no group code, name, phone number or secret.
- Current service UUID is a development placeholder. Reserve an Alliance-owned UUID before production.

## Platform setup still required

The repository currently contains Dart source and package configuration, but does not yet contain generated Android/iOS runner projects. On a computer with Flutter installed, run from `alliance-guardian`:

```bash
flutter create . --platforms android,ios
flutter pub get
```

Preserve `lib/main.dart`, `lib/services/guardian_ble_service.dart`, `lib/services/guardian_proximity_monitor.dart`, `test/guardian_proximity_monitor_test.dart`, and `pubspec.yaml` when generating platform folders.

### Android
- Android minimum SDK 24 or higher.
- Add the Bluetooth permissions required by the plugin to `android/app/src/main/AndroidManifest.xml`.
- Android 12+ needs nearby-device runtime permissions. The BLE plugin exposes Android authorization methods. The QR scanner plugin declares `CAMERA` and requests it at runtime; no storage permission is needed for QR scanning.
- Test on physical devices; BLE does not work on emulators.

### iOS
- Add `NSBluetoothAlwaysUsageDescription` and `NSCameraUsageDescription` to `ios/Runner/Info.plist` (the latter explains that the camera scans the guide's QR pairing code).
- iOS prompts for CoreBluetooth authorization on first use.
- Background scanning/advertising is not implemented and cannot be guaranteed continuously by iOS.

### Build requirements
- Android builds can be produced on Windows after Flutter and Android SDK setup.
- iOS builds require macOS and Xcode. Cloud macOS build may create an artifact, but installation/testing still requires Apple signing and provisioning.

## Android debug build on GitHub

The repository includes `.github/workflows/alliance-guardian-android.yml`. It generates the Android runner in a clean CI workspace, configures BLE permissions and Android minimum SDK 24, then builds a debug APK and uploads it as the `alliance-guardian-android-debug` artifact for 14 days. Open the repository Actions tab, select **Alliance Guardian Android build**, run it manually, and download the artifact from the completed run. This build workflow has been added but must complete successfully before treating the APK as verified. It is a debug test build, not a Play Store release.

## Developer checks

```bash
flutter pub get
flutter analyze
flutter test
```

## Test matrix before release

- Android ↔ Android
- iPhone ↔ iPhone
- Android ↔ iPhone
- Foreground, locked screen and background
- Battery saver / low-power mode
- Crowded indoor and outdoor environments
- Bluetooth disabled, permission denied, out of range and reconnect
- False-positive and missed-alert rates

## Safety and privacy

Guardian is an additional aid, not a replacement for guide supervision or headcounts. RSSI is affected by walls, crowds, body position, phone models and radio interference. Do not display a precise live distance. Do not claim reliable operation after force-stop, Bluetooth-off, battery exhaustion, or in all iOS background states.


## Encrypted pairing prototype

The guide generates a new random 256-bit pairing key for each advertising session and displays it as a QR code. The pilgrim scans the QR code with the in-app camera; the app validates the 32-byte bundle before enabling BLE pairing. Manual copy/paste remains available as a fallback. The key is transferred directly by the QR image and is not included in BLE advertisements. Heartbeat frames use AES-256-GCM authentication/encryption and monotonically increasing sequence numbers; invalid or replayed frames are ignored. Show the QR only to the intended pilgrim: anyone who photographs or copies it can join that session. The prototype has not yet been security-audited or field-tested, and does not yet provide a separate two-sided identity confirmation. Do not rely on it as a standalone safety system.


## Local verification

From this directory, run `flutter pub get`, `flutter analyze`, and `flutter test` before building for a phone.


## BLE payload sizing

Encrypted heartbeat frames are 38 bytes. On Android the app requests an ATT MTU of 64 bytes, then checks the platform's maximum write length before sending. If the negotiated/platform limit is too small, the connection is stopped with a clear error rather than attempting an unsupported write. This still requires verification on real Android and iPhone hardware.


### QR scanner camera permission

The QR reader uses `mobile_scanner`. Android camera permission is declared by the plugin and requested at runtime; do not add storage permissions for this feature. On iOS, add this entry inside the top-level `<dict>` in `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>نستعمل الكاميرا لمسح رمز الربط السري الذي يعرضه المرشد في Alliance Guardian.</string>
```

The app must also include `NSBluetoothAlwaysUsageDescription` for CoreBluetooth. Keep both explanations specific and visible to users.
