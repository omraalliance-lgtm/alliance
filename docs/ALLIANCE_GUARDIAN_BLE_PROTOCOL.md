# Alliance Guardian — BLE protocol draft

Status: foreground BLE discovery/connection, AES-256-GCM authenticated heartbeat frames, sequence-based replay rejection, and RSSI smoothing are implemented in source. Automated crypto/proximity tests are committed but have not yet been confirmed passing by CI or run on physical phones. This is not a production safety system.

## Selected transport

Package: `bluetooth_low_energy: ^6.2.1`

The package supports Central and Peripheral roles, scanning, connecting, GATT discovery, characteristic writes, and peripheral GATT services. References:
- https://pub.dev/packages/bluetooth_low_energy/versions/6.2.1
- https://pub.dev/documentation/bluetooth_low_energy/latest/

## Current foreground implementation

- Pilgrim scans for the Guardian service UUID, connects to a discovered peripheral, discovers GATT, and resolves the heartbeat characteristic.
- Guide publishes a writable heartbeat characteristic and advertises the public service UUID.
- Guide creates a fresh 256-bit cryptographically random AES key for each session. The pairing bundle is a 32-byte key encoded as base64url (normally 43 characters), shown to the guide and copied/pasted to the intended pilgrim out-of-band. It is not sent over BLE.
- Both roles configure the same one-session secret before the BLE session starts.
- The encrypted heartbeat frame is 38 bytes. The central requests a 64-byte ATT MTU on Android and checks the negotiated/platform maximum write length before enabling the session; if the platform cannot carry one frame, the connection is rejected instead of silently sending truncated data.
- Pilgrim sends an AES-256-GCM authenticated heartbeat every two seconds. The frame contains a protocol version, monotonically increasing 64-bit sequence number, encrypted heartbeat marker and 128-bit authentication tag. Every frame carries a fresh random 96-bit nonce; the version and sequence are authenticated as additional data.
- Guide decrypts and authenticates each frame. Wrong-key, malformed, modified and replayed/out-of-order frames do not refresh the watchdog.
- Ending the guide session clears the in-memory session reference. A new advertising session generates a new random key.
- Guide UI visually marks the heartbeat as missing after 10 seconds without a message.
- Pilgrim calls the BLE connection's `readRSSI` method every two seconds while connected, applies a rolling median to those readings, and uses separate weak/recovery thresholds (hysteresis). Unrelated nearby Guardian devices are ignored. A transient RSSI read error is not itself treated as separation. A sustained weak signal is marked as separation-suspected.
- Unit tests cover sustained weak signal, recovery after repeated strong samples, and one isolated weak-signal spike.
- Foreground system alert sound and haptic feedback are triggered once when either role first suspects separation. These are not background notifications and must be verified on physical devices.
- The heartbeat payload is now encrypted/authenticated, but pairing is manual copy/paste, not a QR handshake or an independently verified identity ceremony. Anyone who obtains the bundle can join as the holder of that secret. No key is stored persistently, but Dart memory zeroization is not guaranteed. This remains a prototype, not a security-audited product.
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

## Security work still required

1. Replace manual secret copy/paste with a QR-based pairing flow and explicit confirmation on both phones.
2. Add a clear session identity/confirmation display so users can verify they paired with the intended nearby person.
3. Consider per-direction keys if heartbeat/acknowledgement becomes bidirectional.
4. Add platform-backed secure memory/storage handling where needed; current session key is memory-only but cannot be reliably zeroized by this Dart implementation.
5. Review the protocol and implementation independently before any safety or production claim.
6. Keep session secrets out of logs, crash reports and analytics. Rotate by creating a new pairing bundle for every session.

The public service UUID is only a discovery hint, not identity or a secret. The authenticated heartbeat proves possession of the session bundle, not a real-world identity. Anyone who obtains the bundle can impersonate its holder.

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
- [x] Add AES-256-GCM authenticated heartbeat encryption and replay rejection (manual out-of-band pairing bundle; QR pairing remains pending).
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
