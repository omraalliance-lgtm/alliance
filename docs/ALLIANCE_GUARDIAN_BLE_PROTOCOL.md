# Alliance Guardian — BLE protocol draft

Status: foreground discovery, connection and a simple heartbeat exchange are present in Dart source. A pure-Dart RSSI smoothing and sustained-weak-signal state machine has also been added with unit tests. This has not yet been built or tested on physical phones. It is not a production safety system.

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
- Pilgrim calls the BLE connection's `readRSSI` method every two seconds while connected, applies a rolling median to those readings, and uses separate weak/recovery thresholds (hysteresis). Unrelated nearby Guardian devices are ignored. A transient RSSI read error is not itself treated as separation. A sustained weak signal is marked as separation-suspected.
- Unit tests cover sustained weak signal, recovery after repeated strong samples, and one isolated weak-signal spike.
- Foreground system alert sound and haptic feedback are triggered once when either role first suspects separation. These are not background notifications and must be verified on physical devices.
- This is a basic transport test only: the marker is not authenticated or encrypted. The pairing and encryption design below remains a planned milestone, not an implemented feature.
- RSSI is shown as dBm. It is not converted to distance.

Development UUIDs (replace before production):
- Service: `7b8e0001-6a2f-4f3c-9d51-414c4c49414e`
- Heartbeat characteristic: `7b8e0003-6a2f-4f3c-9d51-414c4c49414e`

## Proximity state machine

Current development defaults:
- Rolling median window: 5 RSSI samples.
- Weak signal threshold: -85 dBm.
- Recovery threshold: -78 dBm.
- Separation-suspected after 10 seconds of sustained weak signal.
- Recovery after 3 consecutive strong filtered samples.
- Values are engineering starting points only. They require field calibration for phone models, body placement, crowds, buildings and outdoor use.
- 30 m is a requested operating target, not a measurable RSSI distance guarantee.

## Next: secure pairing and protocol

1. Guide creates a cryptographically random, short-lived pairing secret.
2. Pilgrim enters/scans a one-time pairing code; both users explicitly confirm the session.
3. Derive a session key using a vetted cryptographic KDF. Do not invent custom cryptography.
4. Replace the marker byte with authenticated, sequence-numbered heartbeat messages.
5. Reject stale/replayed messages and rotate temporary over-the-air identifiers.
6. End-session invalidates the key and clears temporary local data.

The public service UUID is only a discovery hint, not identity or a secret. The current heartbeat marker must never be treated as proof of identity.

## Platform constraints

- Android minimum SDK 24 for this plugin; platform project and permissions still need generation/configuration.
- iOS requires `NSBluetoothAlwaysUsageDescription`.
- Foreground BLE only in the current implementation.
- iOS background execution is system-controlled; continuous scanning/advertising and instant alerts cannot be guaranteed.
- BLE requires physical devices for testing; emulators are not suitable.

## Verification before enabling protection status

- [ ] Generate Android/iOS runner projects and configure permissions.
- [ ] Build with Flutter and resolve analyzer/compiler issues.
- [ ] Confirm the GitHub Actions Flutter CI workflow passes dependency resolution, analysis and unit tests.
- [ ] Run the RSSI monitor unit tests locally.
- [ ] Verify BLE permission flow on supported Android versions and iOS.
- [ ] Verify service advertising, discovery, connection and heartbeat on Android ↔ Android, iPhone ↔ iPhone, Android ↔ iPhone.
- [ ] Add authenticated pairing, encryption and replay rejection.
- [ ] Add heartbeat loss/reconnect handling and calibrate RSSI thresholds.
- [ ] Add background-capable local notifications where platform rules permit.
- [ ] Verify foreground sound and haptic behavior on physical devices.
- [ ] Test locked screen, background, battery saver and Bluetooth toggled off/on.
- [ ] Measure false-positive and missed-alert rates in crowds and indoors.
- [ ] Only then label a session as protected or enable separation alerts.

## Privacy and safety

- No GPS, internet account, contact list, phone number or user name required.
- Explicit opt-in, visible active indicator and stop control on both roles.
- Clear temporary pairing data when a session ends.
- Avoid logging session secrets or stable device identifiers.
- Guardian is supplementary; guides must continue headcounts and direct supervision.
