# Alliance Guardian

A separate Flutter mobile companion for Alliance Travel. One app, two roles: **Pilgrim** and **Guide**.

## Current implementation status

- [x] Initial Arabic role-selection and role screens.
- [x] Product decisions and offline-first BLE architecture documented.
- [x] BLE platform dependency selected: `bluetooth_low_energy` (Central + Peripheral APIs).
- [ ] Native platform folders generated and configured.
- [ ] Real local pairing, session authentication and BLE data exchange.
- [ ] RSSI filtering, separation-state machine and local alerts.
- [ ] Real-device tests on Android and iPhone.

**Important:** The current UI is still a prototype. Adding the BLE dependency does not itself activate Bluetooth. No real pairing, range detection or alert is claimed yet.

## Product decisions

- Android and iOS target; one app with Pilgrim and Guide modes.
- Offline-first: no account, server or internet connection required for the local BLE session.
- Approximate separation target: 30 m. BLE signal strength is not a reliable distance measurement.
- Arabic-first interface, large controls and Alliance Travel visual identity.
- No names or phone numbers in BLE advertisements. Use a random, short-lived session identifier and require confirmation on both phones before joining.

## BLE architecture

The selected `bluetooth_low_energy` package exposes both:
- **Central role:** discover, connect, read/write and subscribe.
- **Peripheral role:** advertise a service and expose GATT characteristics.

This matters because both phones may need to advertise and scan depending on the role and platform. The plugin documents Central and Peripheral support on Android and iOS. Physical phones are required; emulators do not provide a valid BLE test environment.

### Proposed session flow

1. Guide creates a random session code and short-lived cryptographic session token.
2. Pilgrim enters/scans the code and sees the guide's matching session.
3. Both users confirm the pairing request.
4. Devices exchange only rotating session identifiers and heartbeat data over BLE.
5. The app smooths RSSI readings and uses hysteresis plus a sustained-loss timer before changing state.
6. The app shows **قريب / إشارة ضعيفة / ابتعاد محتمل / انقطع الاتصال** and can trigger local vibration/notification.
7. End session invalidates the token and clears local session data.

The 30 m setting is only a configurable signal threshold to calibrate in field tests, never a guaranteed distance.

## Platform setup

### Android

- Minimum Android SDK: **24** for the selected BLE package.
- Add the Bluetooth permissions required by the package and Android version to the app manifest.
- Request runtime permissions on supported Android versions.
- Verify behavior with screen locked and battery optimization enabled.

### iOS

- Add `NSBluetoothAlwaysUsageDescription` to `ios/Runner/Info.plist`.
- Evaluate the CoreBluetooth background mode only after foreground BLE works.
- iOS background execution is system-controlled; continuous scanning/advertising and instant alerts cannot be guaranteed.

### Build requirements

- Android builds can be produced on Windows after Flutter and Android SDK setup.
- iOS builds require macOS and Xcode. A cloud macOS build may create an iOS artifact, but device installation/testing still needs Apple signing and provisioning.
- BLE tests must use physical devices.

## Developer setup

From this directory:

```bash
flutter create . --platforms android,ios
flutter pub get
flutter analyze
flutter test
```

When `flutter create` is run in an existing folder, preserve the existing `lib/main.dart` and `pubspec.yaml`.

For Android, verify the generated app's minimum SDK is at least 24. For iOS, add the Bluetooth usage description before running on a phone.

## Test matrix before release

- Android ↔ Android
- iPhone ↔ iPhone
- Android ↔ iPhone
- App foreground and screen locked
- Battery saver / low-power mode
- Crowded indoor and outdoor environments
- Bluetooth disabled, permission denied, and device out of range
- Reconnect after temporary signal loss

## Safety and privacy

Alliance Guardian is an additional aid, not a replacement for guide supervision or headcounts. RSSI is affected by walls, crowds, body position, phone models and radio interference. The UI must not display a precise live distance unless a separate validated ranging technology is introduced.
