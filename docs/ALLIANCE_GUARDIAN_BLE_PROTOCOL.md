# Alliance Guardian — BLE protocol draft

Status: engineering specification for the MVP. This is not yet implemented or field-tested.

## Selected Flutter transport

Package: `bluetooth_low_energy: ^6.2.1`

Reason: the plugin documents both Central and Peripheral APIs on Android and iOS. Guardian needs both advertising and scanning; a central-only plugin would not cover the Guide/Pilgrim flow by itself.

Package documentation: https://pub.dev/packages/bluetooth_low_energy

Platform constraints:
- Android minimum SDK 24 for this package.
- iOS requires `NSBluetoothAlwaysUsageDescription`.
- BLE must be tested on physical devices, not emulators.
- iOS background execution is best-effort and controlled by iOS. The product must not promise uninterrupted background alerts.

## BLE service identity

Reserve a project-owned 128-bit UUID before production release. The UUID below is a development placeholder and must be replaced with a UUID generated for Alliance Travel before publishing:

- Service: `7b8e0001-6a2f-4f3c-9d51-414c4c49414e`
- Session status characteristic (read + notify): `7b8e0002-6a2f-4f3c-9d51-414c4c49414e`
- Heartbeat characteristic (write + notify): `7b8e0003-6a2f-4f3c-9d51-414c4c49414e`

Do not place the pairing code, user name, phone number, or long-lived identifier in BLE advertisement data. Apple platforms restrict what can be advertised; the service UUID is the discovery hint, not an identity or secret.

## Pairing handshake

1. Guide creates a cryptographically random session secret and a short-lived, human-readable pairing code.
2. Pilgrim enters the code or scans the guide's QR. QR/code payload contains a session nonce and expiry, not personal information.
3. Devices discover the Guardian service and exchange a challenge/response over GATT.
4. Both sides show the group/role and require explicit confirmation.
5. Derive a session key from the pairing secret using a standard, reviewed cryptographic KDF. Do not invent custom cryptography.
6. Use authenticated, sequence-numbered heartbeat messages. Reject stale or replayed messages.
7. Rotate the over-the-air session identifier periodically. End-session invalidates the key and clears local state.

The code is a pairing bootstrap, not a substitute for cryptographic authentication. Production implementation must use a vetted crypto library and threat-model review.

## Heartbeat and proximity state

Suggested starting values for field calibration only:
- Heartbeat interval: 2 seconds while foregrounded.
- RSSI sampling: use available advertisement/connection RSSI samples; do not infer metres from a single sample.
- Smooth samples with a rolling median or exponential moving average.
- Enter "weak signal" only after multiple consecutive weak samples.
- Enter "separation suspected" only after a sustained timeout (initial test value: 10 seconds).
- Return to "nearby" only after a stronger recovery threshold is sustained (hysteresis).
- Mark "disconnected" when the GATT link or heartbeat is absent beyond the reconnect grace period.

The 30 m preference is a field-tuned alert profile, not a physical distance measurement. Tune thresholds separately for device families and test crowded indoor/outdoor settings.

## User-visible states

- Nearby — heartbeat and signal are stable.
- Weak signal — signal is fluctuating; ask the group to stay close.
- Separation suspected — sustained weak/lost signal; alert both roles locally.
- Reconnecting — retrying discovery/connection.
- Disconnected — no valid heartbeat after the timeout.
- Bluetooth unavailable — radio disabled, permission denied, or unsupported.

Never label "weak signal" as a confirmed separation. Provide a manual "I'm safe / I found the group" acknowledgement and a clear stop-session action.

## Privacy and safety requirements

- No GPS, internet account, contact list, phone number, or user name required.
- Do not silently track: explicit opt-in, visible active indicator, and stop control on both roles.
- Clear temporary pairing data when a session ends.
- Avoid logging session secrets or stable device identifiers.
- Alerts are supplementary; guides must continue headcounts and direct supervision.
- Do not claim reliable operation after force-stop, Bluetooth-off, battery exhaustion, or in all iOS background states.

## Verification before enabling the UI buttons

- [ ] Confirm BLE state and permission flow on Android 12+ and older supported Android versions.
- [ ] Confirm advertising and scanning behavior on iPhone models and iOS versions supported.
- [ ] Pair Android↔Android, iPhone↔iPhone, and Android↔iPhone.
- [ ] Validate authenticated pairing and replay rejection.
- [ ] Measure false-positive and missed-alert rates in crowds and indoors.
- [ ] Test locked screen, background, battery saver, Bluetooth toggled off/on, and app restart.
- [ ] Confirm local notification, sound and vibration behavior.
- [ ] Only then enable "Create group" and "Pair" in the app.
