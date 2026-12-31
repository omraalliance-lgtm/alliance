# Alliance Guardian — BLE protocol draft

Status: the first foreground discovery/advertising path is present in Flutter source, but has not been built or field-tested. This document specifies the next engineering steps, not completed functionality.

## Selected Flutter transport

Package: `bluetooth_low_energy: ^6.2.1`

The package provides Central (scan/connect) and Peripheral (GATT service/advertising) APIs on Android and iOS. See https://pub.dev/packages/bluetooth_low_energy and https://pub.dev/documentation/bluetooth_low_energy/latest/.

## Current foreground proof-of-concept

- Pilgrim screen starts Central discovery filtered by the Guardian service UUID.
- Guide screen registers a GATT service with a heartbeat characteristic and advertises the service UUID.
- Advertisement contains only the public service UUID; it does not contain a name, phone number, group code or secret.
- Pilgrim displays raw RSSI in dBm. No conversion to metres is made.
- The UI explicitly says pairing, separation detection and alerts are not yet complete.

Development UUIDs (replace with an Alliance-owned UUID before release):
- Service: `7b8e0001-6a2f-4f3c-9d51-414c4c49414e`
- Heartbeat characteristic: `7b8e0003-6a2f-4f3c-9d51-414c4c49414e`

## Next: authenticated pairing and GATT exchange

1. Guide creates a cryptographically random session secret and short-lived pairing code.
2. Pilgrim enters/scans the code. The QR/code payload contains a nonce and expiry, not personal information.
3. Pilgrim discovers the Guardian service and connects as a GATT Central.
4. Both users see role/session details and explicitly confirm.
5. Derive a session key using a vetted cryptographic KDF; do not invent custom cryptography.
6. Exchange authenticated, sequence-numbered heartbeat messages. Reject stale and replayed messages.
7. Rotate over-the-air session identifiers periodically. End-session invalidates the key and clears local state.

The public service UUID is only a discovery hint, not an identity or secret. Pairing code is a bootstrap, not cryptographic authentication by itself.

## Proximity state machine

Suggested starting values for field calibration only:
- Heartbeat interval: 2 seconds while foregrounded.
- Smooth RSSI with rolling median or exponential moving average.
- Enter weak-signal state only after several consecutive weak samples.
- Enter separation-suspected state only after sustained loss (initial test value: 10 seconds).
- Return to nearby only after a stronger recovery threshold is sustained (hysteresis).
- Disconnected when GATT link or authenticated heartbeat remains absent beyond a reconnect grace period.

The 30 m preference is a field-tuned alert profile, not a physical distance measurement. Tune by device family and test crowded indoor/outdoor settings.

## Platform constraints

- Android minimum SDK 24 for the selected plugin; configure manifest and runtime permissions.
- iOS requires `NSBluetoothAlwaysUsageDescription`.
- Foreground BLE only in the current implementation. Background BLE behavior is not implemented.
- iOS background execution is system-controlled; continuous scanning/advertising and instant alerts cannot be guaranteed.
- BLE requires physical devices for testing.

## Verification before enabling protection status

- [ ] Build with Flutter and resolve analyzer/compiler issues.
- [ ] Confirm BLE permission flow on supported Android versions and iOS.
- [ ] Verify iPhone and Android service advertisement/discovery.
- [ ] Connect and complete authenticated pairing on both sides.
- [ ] Validate replay rejection and session expiry.
- [ ] Test heartbeat, RSSI smoothing, hysteresis and reconnect.
- [ ] Measure false-positive and missed-alert rates in crowds and indoors.
- [ ] Test locked screen, background, battery saver and Bluetooth toggled off/on.
- [ ] Confirm local notification, sound and vibration behavior.
- [ ] Only then label a session as protected or enable separation alerts.

## Privacy and safety

- No GPS, internet account, contact list, phone number or user name required.
- Explicit opt-in, visible active indicator and stop control on both roles.
- Clear temporary pairing data when a session ends.
- Avoid logging session secrets or stable device identifiers.
- Guardian is supplementary; guides must continue headcounts and direct supervision.
