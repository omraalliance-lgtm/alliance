# Alliance Guardian

A separate Flutter mobile companion for Alliance Travel. One app, two roles: **Pilgrim** and **Guide**.

## Current implementation status

- [x] Arabic role selection and separate Pilgrim / Guide screens.
- [x] BLE plugin dependency added: `bluetooth_low_energy: ^6.2.1`.
- [x] Foreground BLE scan for the Guardian service UUID.
- [x] Foreground GATT service registration and service-UUID advertising in Guide mode.
- [x] Pilgrim screen displays discovered Guardian advertisements and raw RSSI.
- [ ] Connect to a discovered phone and complete a real GATT handshake.
- [ ] Secure, mutually confirmed pairing and group-code workflow.
- [ ] Heartbeat protocol, RSSI filtering, separation-state machine and local alerts.
- [ ] Background execution and real-device test matrix.

**Honest status:** the app now contains the first BLE discovery/advertising code path, but it has not been built or run on physical phones in this workspace. Do not treat discovery as pairing, proximity monitoring, or a safety alert. The UI labels this as an early foreground test.

## Product decisions

- Android and iOS target; one app with Pilgrim and Guide modes.
- Offline-first local BLE session; no internet account or backend required.
- Approximate separation target: 30 m. RSSI is not a reliable distance measurement.
- Arabic-first interface and Alliance Travel visual identity.
- No names or phone numbers in BLE advertisements.

## BLE implementation

The first transport uses `bluetooth_low_energy` 6.2.1, which provides Central and Peripheral APIs:
- Pilgrim: Central scans for the Alliance Guardian service UUID.
- Guide: Peripheral publishes a GATT service and advertises its public service UUID.
- Advertisement contains no group code, name, phone number or secret.
- Raw RSSI is displayed as dBm only; it is not converted to metres.

The current service UUID is a development placeholder. Generate and reserve an Alliance Travel UUID before production distribution.

## Platform setup

### Android
- Android minimum SDK must be 24 or higher.
- Add the Bluetooth permissions required by the plugin to `android/app/src/main/AndroidManifest.xml`.
- Android 12+ requires the appropriate runtime nearby-device permissions. Review the plugin documentation and request permissions at runtime.
- Test scanning and advertising on real devices; emulators do not provide BLE.

### iOS
- Add `NSBluetoothAlwaysUsageDescription` to `ios/Runner/Info.plist` with a clear user-facing explanation.
- iOS system authorization appears when CoreBluetooth is first used.
- Background scanning/advertising is not implemented. iOS background execution is system-controlled and cannot be promised continuously.

### Build requirements
- Android builds can be produced on Windows after Flutter and Android SDK setup.
- iOS builds require macOS and Xcode. A cloud macOS build may create an iOS artifact, but device installation/testing still needs Apple signing and provisioning.

## Developer setup

From this directory:

```bash
flutter create . --platforms android,ios
flutter pub get
flutter analyze
flutter test
```

If `flutter create` is run in an existing folder, preserve `lib/main.dart`, `lib/services/guardian_ble_service.dart`, and `pubspec.yaml`. Then configure the Android manifest and iOS Info.plist as described above.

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
