# Alliance Guardian — BLE protocol draft

Status: foreground discovery, connection and a simple heartbeat exchange are now implemented in Dart source. This has not yet been built or tested on physical phones. It is not a production safety system.

## Selected transport

Package: `bluetooth_low_energy: ^6.2.1`

The package supports Central and Peripheral roles, scanning, connecting, GATT discovery, characteristic writes, and peripheral GATT services. References:
- https://pub.dev/packages/bluetooth_low_energy/versions/6.2.1
- https://pub.dev/documentation/bluetooth_low_energy/latest/

## Current foreground implementation

- Pilgrim scans for the Guardian service UUID, connects to a discovered peripheral, discovers GATT, and resolves the heartbeat characteristic.
- Guide publishes a writable heartbeat characteristic and advertises the public service UUID.
- Pilgrim writes a one-byte heartbeat marker every two seconds.
- Guide acknowledges writes and records the last heartbeat time.
- Guide UI visually marks the heartbeat as missing after 10 seconds without a message.
- This is a basic transport test only: the marker is not authenticated or encrypted, and there is no sound/vibration notification yet.
- Raw RSSI is shown only as dBm. It is not converted to distance.

Development UUIDs (replace before production):
- Service: `7b8e0001-6a2f-4f3c-9d51-414c4c49414e`
- Heartbeat characteristic: `7b8e0003-6a2f-4f3c-9d51-414c4c49414e`

## Next: secure pairing and protocol

1. Guide creates a cryptographically random, short-lived pairing secret.
2. Pilgrim enters/scans a one-time pairing code; both users explicitly confirm the session.
3. Derive a session key using a vetted cryptographic KDF. Do not invent custom cryptography.
4. Replace the marker byte with authenticated, sequence-numbered heartbeat messages.
5. Reject stale/replayed messages and rotate temporary over-the-air identifiers.
6. End-session invalidates the key and clears temporary local data.

The public service UUID is only a discovery hint, not identity or a secret. The current heartbeat marker must never be treated as proof of identity.

## Proximity state machine

Suggested starting values for field calibration only:
- Heartbeat interval: 2 seconds while foregrounded.
- Mark heartbeat missing after 10 seconds without a message (current visual watchdog).
- Smooth RSSI with rolling median or exponential moving average.
- Enter weak-signal state only after several consecutive weak samples.
- Use hysteresis for recovery and sustained-loss thresholds to reduce false alarms.
- The 30 m preference is a field-tuned alert profile, not a physical distance measurement.

## Platform constraints

- Android minimum SDK 24 for this plugin; platform project and permissions still need generation/configuration.
- iOS requires `NSBluetoothAlwaysUsageDescription`.
- Foreground BLE only in the current implementation.
- iOS background execution is system-controlled; continuous scanning/advertising and instant alerts cannot be guaranteed.
- BLE requires physical devices for testing; emulators are not suitable.

## Verification before enabling protection status

- [ ] Generate Android/iOS runner projects and configure permissions.
- [ ] Build with Flutter and resolve analyzer/compiler issues.
- [ ] Verify BLE permission flow on supported Android versions and iOS.
- [ ] Verify service advertising, discovery, connection and heartbeat on Android ↔ Android, iPhone ↔ iPhone, Android ↔ iPhone.
- [ ] Add authenticated pairing, encryption and replay rejection.
- [ ] Add heartbeat loss/reconnect handling and RSSI smoothing/hysteresis.
- [ ] Add local notification, sound and vibration behavior.
- [ ] Test locked screen, background, battery saver and Bluetooth toggled off/on.
- [ ] Measure false-positive and missed-alert rates in crowds and indoors.
- [ ] Only then label a session as protected or enable separation alerts.

## Privacy and safety

- No GPS, internet account, contact list, phone number or user name required.
- Explicit opt-in, visible active indicator and stop control on both roles.
- Clear temporary pairing data when a session ends.
- Avoid logging session secrets or stable device identifiers.
- Guardian is supplementary; guides must continue headcounts and direct supervision.
