# Alliance Guardian — Technical plan

## Product decision
- Product: one mobile app with two modes: Pilgrim and Guide.
- Platforms: Android and iOS.
- Offline-first: no account, cloud service, or internet required for proximity alerts.
- Initial alert target: approximately 30 metres, configurable by the guide in a later iteration.
- Existing Alliance Travel website remains intact and independent; this mobile companion must not replace or break it.

## Important feasibility note
A static GitHub Pages/PWA website cannot reliably provide continuous Bluetooth Low Energy (BLE) scanning/advertising and background alerts on both Android and iOS. Web Bluetooth support is browser-dependent and does not provide the background behavior required here. Therefore Guardian must be a native mobile app (recommended implementation: Flutter with native BLE/background integrations), not a pretend Bluetooth feature added to index.html.

BLE RSSI is only a rough proximity signal, not a dependable distance meter. Walls, crowds, phones, body position, radio interference, and device models can cause false alerts. “30 m” is a calibrated threshold estimate, not a guaranteed radius. The app must use hysteresis and a sustained-loss timer to reduce false positives, and display “signal weak / check manually” rather than claim an exact distance.

## User flow
1. Guide creates an offline group and displays a short-lived QR/pairing code.
2. Pilgrim scans/pairs locally with the guide device; no internet is used.
3. Both devices confirm the group and show a clear active-protection state.
4. Devices exchange rotating session identifiers over BLE; no phone number, GPS, or personal profile is needed.
5. The app samples RSSI and smooths it. If the signal remains below the calibrated threshold for a sustained period, both devices issue a local notification, vibration, and optional spoken warning.
6. When the signal stabilizes again, both devices issue a “connection restored” notice.
7. Guide view lists locally paired pilgrims and each device's state: nearby, weak signal, separated, or disconnected.

## Pairing and privacy
- Pairing must require an explicit action and a confirmation on both devices.
- Use a random session/group identifier and rotating BLE identifiers; do not broadcast names or phone numbers.
- Store only the minimum group state locally; clear it when the guide ends the group.
- Provide an obvious stop/disconnect control and explain Bluetooth permissions.
- Do not silently track people. Every pilgrim must opt in and see when protection is active.

## Technical architecture
- Flutter app with two modes in one binary.
- BLE layer: platform-specific Android/iOS implementations, with a reviewed BLE plugin as a starting point.
- Local state: encrypted/local app storage for temporary pairing state only.
- Alerts: native local notifications, vibration, and optional text-to-speech.
- No backend in the first release.
- Android: handle nearby-device/Bluetooth permissions and foreground service requirements where applicable.
- iOS: declare Bluetooth usage descriptions and background capabilities only where supported; iOS may suspend background work and restrict BLE advertising/scanning. Do not promise uninterrupted background detection on iPhone until validated on real devices.

## MVP milestones
1. UX prototype: role chooser, guide group creation, pilgrim pairing, active state, alerts screen.
2. BLE proof of concept: Android-to-Android and iPhone-to-iPhone pairing and RSSI sampling.
3. Cross-platform tests: Android-to-iPhone and iPhone-to-Android, screen locked, app backgrounded, battery saver, crowded indoor/outdoor conditions.
4. Tune signal smoothing, separation timeout, reconnect logic, and false-positive rate.
5. Add accessibility, Arabic/French/English, large controls, and optional voice alerts.
6. Release signed Android/iOS builds only after field testing and platform permission review.

## MVP acceptance criteria
- Both roles can pair locally without internet.
- Both devices receive a separation alert after a sustained weak/lost signal and a recovery alert after reconnection.
- The UI clearly distinguishes weak signal from confirmed disconnection.
- No exact-distance guarantee is shown.
- Pairing can be stopped and local session data cleared.
- Existing Alliance Travel web files and GitHub Pages deployment remain unchanged.

## Open engineering risks
- BLE range and RSSI vary substantially across devices and environments.
- iOS background behavior is constrained by the operating system.
- Some Android vendors aggressively stop background processes.
- A phone with Bluetooth disabled, battery exhausted, or app force-stopped cannot be monitored.
- This is a supplementary group-safety aid, not a replacement for headcounts, guide supervision, or emergency procedures.
