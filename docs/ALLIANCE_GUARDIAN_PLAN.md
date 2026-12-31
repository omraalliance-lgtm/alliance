# Alliance Guardian — Technical plan

## Product decision
- Product: one mobile app with two modes: Pilgrim and Guide.
- Platforms: Android and iOS.
- Offline-first: no account, cloud service, or internet required for the local proximity session.
- Initial alert target: approximately 30 metres, configurable later and calibrated by field tests.
- Existing Alliance Travel website remains intact and independent; Guardian must not replace or break it.

## Implementation choice
- Flutter mobile app.
- BLE package selected: `bluetooth_low_energy: ^6.2.1`, which documents both Central and Peripheral APIs on Android and iOS.
- Android minimum SDK for this package: 24.
- iOS requires a Bluetooth usage description in Info.plist.
- Physical devices are required for BLE testing; emulators are not valid BLE test devices.
- Detailed protocol draft: [ALLIANCE_GUARDIAN_BLE_PROTOCOL.md](ALLIANCE_GUARDIAN_BLE_PROTOCOL.md).

## Important feasibility note
A static GitHub Pages/PWA website cannot reliably provide continuous BLE scanning/advertising and background alerts on both Android and iOS. Guardian must be a native mobile app, not a pretend Bluetooth feature added to the existing website.

BLE RSSI is only a rough proximity signal, not a dependable distance meter. Walls, crowds, phone placement, radio interference, and device models can cause false alerts. “30 m” is a calibrated threshold estimate, not a guaranteed radius. Use smoothing, hysteresis and sustained-loss timers. Show “weak signal” or “possible separation” rather than an exact distance.

## User flow
1. Guide creates an offline session and displays a short-lived one-time pairing code (QR can be added later if useful).
2. Pilgrim enters/scans the code and discovers the local Guardian service.
3. Both users confirm the pairing request.
4. Devices exchange authenticated, rotating session identifiers and heartbeat data over BLE.
5. App smooths signal readings and evaluates sustained signal loss.
6. Both devices issue local notification/vibration when separation is suspected, and a recovery notice when the link stabilizes.
7. Guide view lists locally paired pilgrims and each device state: nearby, weak signal, separation suspected, or disconnected.

## Pairing and privacy
- Pairing requires explicit action and confirmation on both devices.
- Use a random session identifier, short-lived pairing secret and rotating BLE identifiers.
- Never broadcast names, phone numbers, or the pairing secret.
- Store only minimum temporary group state locally; clear it when the session ends.
- Provide an obvious stop/disconnect control and explain Bluetooth permissions.
- Do not silently track people. Every pilgrim must opt in and see when protection is active.
- Use a vetted cryptographic KDF and authenticated messages; do not invent custom cryptography.

## Technical architecture
- Flutter app with two modes in one binary.
- BLE layer uses Central and Peripheral roles as required by each phone/platform.
- Local state: temporary app storage only; protect session secrets.
- Alerts: native local notifications, vibration, optional spoken warning.
- No backend in the first release.
- Android: handle nearby-device/Bluetooth permissions and foreground-service requirements where applicable.
- iOS: declare Bluetooth usage descriptions and evaluate supported background modes only after foreground BLE works. iOS may suspend background work; uninterrupted background detection is not guaranteed.

## MVP milestones
1. UX prototype: role chooser, group creation, pilgrim pairing, active state, alerts screen.
2. BLE proof of concept: foreground discovery, advertising, GATT handshake and RSSI sampling.
3. Cross-platform tests: Android↔Android, iPhone↔iPhone and cross-platform, including locked screen and background.
4. Tune smoothing, separation timeout, reconnect logic and false-positive rate.
5. Add accessibility, Arabic/French/English, large controls and optional voice alerts.
6. Release signed Android/iOS builds only after field testing and platform permission review.

## MVP acceptance criteria
- Both roles can pair locally without internet.
- Both devices receive a separation alert after sustained weak/lost signal and a recovery alert after reconnection.
- UI distinguishes weak signal from confirmed disconnection.
- No exact-distance guarantee is shown.
- Pairing can be stopped and local session data cleared.
- Existing Alliance Travel web files and GitHub Pages deployment remain unchanged.

## Open engineering risks
- BLE range and RSSI vary substantially across devices and environments.
- iOS background behavior is constrained by the operating system.
- Some Android vendors aggressively stop background processes.
- A phone with Bluetooth disabled, battery exhausted, or app force-stopped cannot be monitored.
- Guardian is a supplementary group-safety aid, not a replacement for headcounts, guide supervision, or emergency procedures.
